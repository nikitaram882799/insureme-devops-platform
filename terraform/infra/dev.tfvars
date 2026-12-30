aws_region   = "us-east-1"
project_name = "insureme"
environment  = "dev"
domain_name  = "nikitatech.in"

# Reuse the existing InsureMe VPC and its two private subnets.
vpc_id = "vpc-0de9718514a7597f5"
private_subnet_ids = [
  "subnet-0148f9e247a43ac95",
  "subnet-0a0e23d62a2248a3d"
]

# Existing public subnet already associated with the internet-gateway route table.
public_subnet_id = "subnet-0140348788023306e"

image_tag      = "26aea35"
container_port = 8081

# Set to a supported EKS version in your AWS region if you want to pin it.
# eks_cluster_version = "1.xx"
eks_node_instance_types = ["t3.medium"]
eks_node_desired_size   = 2
eks_node_min_size       = 1
eks_node_max_size       = 3

db_name              = "insuremedb"
db_username          = "insuremeadmin"
db_instance_class    = "db.t3.micro"
db_allocated_storage = 20
