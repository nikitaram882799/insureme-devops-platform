
output "aws_region" {
  value = var.aws_region
}

output "vpc_id" {
  value = data.aws_vpc.existing.id
}

output "private_subnet_ids" {
  value = data.aws_subnets.private.ids
}

output "ecr_repository_url" {
  value = data.aws_ecr_repository.existing.repository_url
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  value = module.eks.cluster_security_group_id
}

output "rds_endpoint" {
  value = module.rds.db_endpoint
}

output "rds_secret_arn" {
  value = module.rds.master_user_secret_arn
}

output "application_url" {
  value = "https://insureme.${var.domain_name}"
}

output "route53_zone_id" {
  value = "Z03546697F6FFRDJG304"
}

output "acm_certificate_arn" {
  value = data.aws_acm_certificate.existing.arn
}

output "nat_instance_id" {
  value = aws_instance.nat_instance.id
}

output "nat_instance_public_ip" {
  value = aws_eip.nat_instance.public_ip
}

output "private_egress_route_table_id" {
  value = aws_route_table.private_egress.id
}
