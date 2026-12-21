output "ec2_instance_id" {
  description = "ID of the EC2 instance"
  value       = module.ec2.instance_id
}

output "ec2_private_ip" {
  description = "Private IP of the EC2 instance"
  value       = module.ec2.private_ip
}

output "ec2_public_ip" {
  description = "Public IP of the EC2 instance"
  value       = module.ec2.public_ip
}

output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = module.ecr.repository_url
}

output "security_group_id" {
  description = "ID of the EC2 Security Group"
  value       = module.security_group.security_group_id
}

output "iam_role_name" {
  description = "Name of the EC2 IAM role"
  value       = module.iam.role_name
}
