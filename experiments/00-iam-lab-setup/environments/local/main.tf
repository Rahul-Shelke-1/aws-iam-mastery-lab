# floci user
resource "aws_iam_user" "floci" {
  name = var.iam_user_name
  path = var.iam_user_path

  tags = {
    Name        = var.iam_user_name
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "OpenTofu"
    Experiment  = "00-lam-lab-setup"
    Purpose     = "Infra provisioning & varification"
  }
}

resource "aws_iam_role" "tofu_dev" {
  name = "tofu-dev"

  assume_role_policy = file(policy)
}