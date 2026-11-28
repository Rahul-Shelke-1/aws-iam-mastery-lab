# 1. Create the IAM user
resource "aws_iam_user" "floci" {
  name = var.iam_user_name
  path = var.iam_user_path

  tags = {
    User        = var.iam_user_name
    Experiment  = "00-lam-lab-setup"
    Purpose     = "Infra provisioning and varification"
  }
}



# 2. Create the IAM Role with a Trust Policy allowing the user to assume it
resource "aws_iam_role" "tofu_assumed_role" {
  name = "tofu-dev"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_user.floci.arn
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    User        = var.iam_user_name
    Experiment  = "00-lam-lab-setup"
    Purpose     = "Infra provisioning and varification"
  }
}

# 3. Create the Permissions Policy for the Role
resource "aws_iam_policy" "tofu_dev_role_policy" {
  name        = "tofu-dev-role-policy"
  description = "Permissions granted when assuming tofu-dev-role"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetObject"
        ]
        Resource = "*"
      }
    ]
  })
}

# 4. Attach the Policy to the Role
resource "aws_iam_role_policy_attachment" "tofu_dev_role_policy_attach" {
  role       = aws_iam_role.tofu_assumed_role.name
  policy_arn = aws_iam_policy.tofu_dev_role_policy.arn
}

# 5. Create S3 bucket for backend
resource "aws_s3_bucket" "tofu_state" {
  bucket = var.state_bucket_name

  tags = {
    Bucket_Name = var.state_bucket_name
    Purpose   = "Provision OpenTofu State"
  }
}

resource "aws_s3_bucket_versioning" "tofu_state" {
  bucket = aws_s3_bucket.tofu_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tofu_state" {
  bucket = aws_s3_bucket.tofu_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}