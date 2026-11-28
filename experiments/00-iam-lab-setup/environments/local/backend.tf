# terraform {
#   backend "s3" {
#     bucket                      = "aws-iam-mastery-tofu-state"
#     key                         = "experiments/00/terraform.tfstate"
#     region                      = "ap-south-1"
#     encrypt                     = true
#     use_lockfile                = true
#     access_key                  = "test"
#     secret_key                  = "test"
#     skip_credentials_validation = true
#     skip_metadata_api_check     = true
#     skip_requesting_account_id  = true
#     use_path_style              = true
#     profile                     = "floci"

#     endpoints = {
#       s3  = "http://localhost:4566"
#       sts = "http://localhost:4566"
#     }
#   }
# }