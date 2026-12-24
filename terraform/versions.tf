terraform {
  # 1.10 is the first version that locks the state in S3 without DynamoDB.
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # The bucket is chosen at init, so the same code works in any account:
  #   terraform init -backend-config=backend.hcl
  backend "s3" {}
}
