terraform {
  backend "s3" {
    bucket       = "aws-iam-mastery-tofu-state-new"
    key          = "experiments/00/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
    profile      = "terraform-sandbox-tofu-dev"
  }
}