module "security_group" {
  source = "./modules/security-group"

  name              = "demo-devops-ec2-sg"
  description       = "Security group for demo-devops application"
  vpc_id            = var.vpc_id
  allowed_ipv4_cidr = var.allowed_ipv4_cidr

}
moved {
  from = aws_security_group.demo_devops
  to   = module.security_group.aws_security_group.this
}
module "iam" {
  source = "./modules/iam"

  role_name             = "demo-devops-ec2-role"
  role_description      = "Allows EC2 instances to pull Docker images from Amazon ECR and use Systems Manager."
  instance_profile_name = "demo-devops-ec2-role"
}
moved {
  from = aws_iam_role.demo_devops_ec2
  to   = module.iam.aws_iam_role.this
}

moved {
  from = aws_iam_instance_profile.demo_devops_ec2
  to   = module.iam.aws_iam_instance_profile.this
}

moved {
  from = aws_iam_role_policy_attachment.ssm
  to   = module.iam.aws_iam_role_policy_attachment.ssm
}

moved {
  from = aws_iam_role_policy_attachment.ecr_readonly
  to   = module.iam.aws_iam_role_policy_attachment.ecr_readonly
}

module "ecr" {
  source = "./modules/ecr"

  repository_name      = "demo-devops"
  image_tag_mutability = "MUTABLE"
  scan_on_push         = false
}
moved {
  from = aws_ecr_repository.demo_devops
  to   = module.ecr.aws_ecr_repository.this
}
module "ec2" {
  source = "./modules/ec2"

  ami                  = var.ami_id
  instance_type        = var.instance_type
  key_name             = var.key_name
  subnet_id            = var.subnet_id
  security_group_ids   = [module.security_group.security_group_id]
  iam_instance_profile = module.iam.instance_profile_name
}
moved {
  from = aws_instance.demo_devops
  to   = module.ec2.aws_instance.this
}
