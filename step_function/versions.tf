terraform {
  required_providers {
    aws = { # tflint-ignore: terraform_unused_required_providers
      source  = "hashicorp/aws"
      version = ">= 6.20"
    }
  }
  required_version = ">= 1.4"
}
