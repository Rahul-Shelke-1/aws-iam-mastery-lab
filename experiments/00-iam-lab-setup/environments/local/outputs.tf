# iam user output
output "iam_user_name" {
  description = "IAM user name."
  value       = aws_iam_user.floci.name
}

output "iam_user_arn" {
  description = "ARN of the IAM user."
  value       = aws_iam_user.floci.arn
}

output "iam_user_unique_id" {
  description = "AWS-generated unique identifier for the IAM user."
  value       = aws_iam_user.floci.unique_id
}

output "iam_user_path" {
  description = "Path assigned to the IAM user."
  value       = aws_iam_user.floci.path
}

# iam role output

output "tofu_role_arn" {
  description = "ARN of the IAM Role."
  value       = aws_iam_role.tofu_assumed_role.arn
}

output "tofu_policy_arn" {
  description = "ARN of the IAM Role Policy."
  value       = aws_iam_policy.tofu_dev_role_policy.arn
}

# s3 bucket output

output "state_bucket_name" {
  value = aws_s3_bucket.tofu_state.bucket
}

output "state_bucket_arn" {
  value = aws_s3_bucket.tofu_state.arn
}