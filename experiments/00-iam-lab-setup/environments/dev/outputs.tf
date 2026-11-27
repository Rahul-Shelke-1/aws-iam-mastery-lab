output "lab_environment_status" {
  description = "AWS lab environment verification status"

  value = "AWS Lab Environment Configured Successfully!"
}

output "aws_account_id" {
  description = "AWS account ID used by OpenTofu"

  value = data.aws_caller_identity.current.account_id
}

output "aws_caller_arn" {
  description = "IAM role ARN used by OpenTofu"

  value = data.aws_caller_identity.current.arn
}

output "aws_region" {
  description = "AWS region configured for this experiment"

  value = data.aws_region.current.name
}

output "authenticated_identity" {
  description = "Identity used for AWS API requests"

  value = data.aws_caller_identity.current.user_id
}