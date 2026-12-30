
data "aws_vpc" "existing" {
  id = var.vpc_id
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.existing.id]
  }

  filter {
    name   = "subnet-id"
    values = var.private_subnet_ids
  }
}

data "aws_ecr_repository" "existing" {
  name = "${var.project_name}-${var.environment}"
}

data "aws_acm_certificate" "existing" {
  domain      = "insureme.${var.domain_name}"
  statuses    = ["ISSUED"]
  most_recent = true
}

# Existing private subnets
data "aws_subnet" "private" {
  for_each = toset(var.private_subnet_ids)
  id       = each.value
}

# Existing public subnet for NAT instance
data "aws_subnet" "nat_public" {
  id = var.public_subnet_id
}

data "aws_ssm_parameter" "nat_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# NAT instance security group
resource "aws_security_group" "nat_instance" {
  name        = "${var.project_name}-${var.environment}-nat-instance-sg"
  description = "Allow forwarded egress from private subnets"
  vpc_id      = data.aws_vpc.existing.id

  dynamic "ingress" {
    for_each = data.aws_subnet.private

    content {
      description = "Forwarded traffic from ${ingress.value.id}"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = [ingress.value.cidr_block]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-nat-instance-sg"
    Project     = var.project_name
    Environment = var.environment
  }
}

# NAT instance
resource "aws_instance" "nat_instance" {
  ami                         = data.aws_ssm_parameter.nat_ami.value
  instance_type               = "t3.micro"
  subnet_id                   = data.aws_subnet.nat_public.id
  vpc_security_group_ids      = [aws_security_group.nat_instance.id]
  associate_public_ip_address = true
  source_dest_check           = false

  user_data = <<-USERDATA
    #!/bin/bash
    set -euxo pipefail

    dnf install -y nftables

    echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-insureme-nat.conf
    sysctl --system

    cat > /etc/sysconfig/nftables.conf <<'NFT'
    flush ruleset

    table ip insureme_nat {
      chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        ip saddr { ${join(", ", [for subnet in data.aws_subnet.private : subnet.cidr_block])} } oifname != "lo" masquerade
      }
    }

    table ip insureme_filter {
      chain forward {
        type filter hook forward priority filter; policy drop;
        ct state established,related accept
        ip saddr { ${join(", ", [for subnet in data.aws_subnet.private : subnet.cidr_block])} } accept
      }
    }
    NFT

    systemctl enable --now nftables
  USERDATA

  tags = {
    Name        = "${var.project_name}-${var.environment}-nat-instance"
    Project     = var.project_name
    Environment = var.environment
    Role        = "nat"
  }
}

resource "aws_eip" "nat_instance" {
  domain = "vpc"

  tags = {
    Name        = "${var.project_name}-${var.environment}-nat-instance-eip"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_eip_association" "nat_instance" {
  allocation_id = aws_eip.nat_instance.id
  instance_id   = aws_instance.nat_instance.id
}

# Private route table using NAT instance
resource "aws_route_table" "private_egress" {
  vpc_id = data.aws_vpc.existing.id

  route {
    cidr_block           = "0.0.0.0/0"
    network_interface_id = aws_instance.nat_instance.primary_network_interface_id
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-private-nat-instance-rt"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_route_table_association" "private_egress" {
  for_each = toset(var.private_subnet_ids)

  subnet_id      = each.value
  route_table_id = aws_route_table.private_egress.id
}

# EKS cluster
module "eks" {
  source = "../modules/eks"

  project_name       = var.project_name
  environment        = var.environment
  subnet_ids         = data.aws_subnets.private.ids
  kubernetes_version = var.eks_cluster_version
  instance_types     = var.eks_node_instance_types
  desired_size       = var.eks_node_desired_size
  min_size           = var.eks_node_min_size
  max_size           = var.eks_node_max_size

  depends_on = [
    aws_route_table_association.private_egress
  ]
}

# RDS security group
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-${var.environment}-rds-sg"
  description = "PostgreSQL access from InsureMe EKS worker nodes"
  vpc_id      = data.aws_vpc.existing.id

  ingress {
    description     = "PostgreSQL from EKS nodes"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [module.eks.cluster_security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-rds-sg"
    Project     = var.project_name
    Environment = var.environment
  }
}

# PostgreSQL RDS
module "rds" {
  source = "../modules/rds"

  project_name          = var.project_name
  environment           = var.environment
  db_name               = var.db_name
  db_username           = var.db_username
  db_instance_class     = var.db_instance_class
  allocated_storage     = var.db_allocated_storage
  private_db_subnet_ids = data.aws_subnets.private.ids
  db_security_group_id  = aws_security_group.rds.id
}
