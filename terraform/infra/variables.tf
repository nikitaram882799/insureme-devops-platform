variable "aws_region" { type = string }
variable "project_name" { type = string }
variable "environment" { type = string }
variable "domain_name" { type = string }
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "public_subnet_id" { type = string }
variable "image_tag" { type = string }
variable "container_port" { type = number }
variable "eks_cluster_version" {
  type    = string
  default = null
}
variable "eks_node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}
variable "eks_node_desired_size" {
  type    = number
  default = 2
}
variable "eks_node_min_size" {
  type    = number
  default = 1
}
variable "eks_node_max_size" {
  type    = number
  default = 3
}
variable "db_name" { type = string }
variable "db_username" { type = string }
variable "db_instance_class" { type = string }
variable "db_allocated_storage" { type = number }
