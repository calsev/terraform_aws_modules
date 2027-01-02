terraform {
  required_providers {
    aws = { # tflint-ignore: terraform_unused_required_providers
      source  = "hashicorp/aws"
      version = ">= 6.57.1"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.0"
    }
  }
  required_version = ">= 1.4"
}
