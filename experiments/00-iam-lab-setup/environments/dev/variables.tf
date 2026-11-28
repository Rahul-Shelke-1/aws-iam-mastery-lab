variable "aws_region" {
  description = "AWS region for provisioning"
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "Base AWS CLI SSO profile"
  type        = string
  default     = "terraform-sandbox-tofu-dev"
}