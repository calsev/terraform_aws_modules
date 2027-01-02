terraform {
  required_providers {
    aws = { # tflint-ignore: terraform_unused_required_providers
      source  = "hashicorp/aws"
      version = ">= 6.57.1"
    }
    # Only for job definitions that hold Batch consumable resources (see main.tf).
    awscc = {
      source  = "hashicorp/awscc"
      version = ">= 1.110"
    }
  }
  required_version = ">= 1.4"
}
