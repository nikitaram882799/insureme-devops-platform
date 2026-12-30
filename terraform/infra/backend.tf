terraform {
  backend "s3" {
    bucket       = "insureme-terraform-state-211125427820-us-east-1"
    key          = "insureme/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
