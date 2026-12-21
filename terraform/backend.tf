terraform {
  backend "s3" {
    bucket       = "demo-devops-terraform-state-347688209913"
    key          = "demo-devops/terraform.tfstate"
    region       = "us-east-1"
    profile      = "devops"
    encrypt      = true
    use_lockfile = true
  }
}
