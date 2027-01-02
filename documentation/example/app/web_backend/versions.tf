terraform {
  backend "s3" {
    bucket       = "example-deploy"
    encrypt      = true
    key          = "tf-backend/app-web-backend.tfstate"
    region       = "us-west-2"
    use_lockfile = true
  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.57.1"
    }
  }
  required_version = ">= 1.3"
}
