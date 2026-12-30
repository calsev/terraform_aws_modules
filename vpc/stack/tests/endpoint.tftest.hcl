mock_provider "aws" {
  override_during = plan
  # Gateway endpoints are associated per route table, keyed by its ID: give each one at plan
  mock_resource "aws_route_table" {}
  mock_resource "aws_vpc" {
    defaults = {
      cidr_block      = "10.0.0.0/21"
      ipv6_cidr_block = "2600:1f18:1234:5600::/56"
    }
  }
}

variables {
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
  vpc_map = {
    # Adds one endpoint to the defaults
    main = {
      endpoint_map_additional = {
        "ecr.dkr" = {
          ip_address_type = "ipv4"
        }
      }
      vpc_cidr_block = "10.0.0.0/21"
    }
    # Takes the defaults alone
    work = {
      vpc_cidr_block = "10.0.8.0/21"
    }
    # Replaces the defaults, and its additive entry with them
    own = {
      endpoint_map = {
        sqs = {}
      }
      endpoint_map_additional = {
        sts = {}
      }
      vpc_cidr_block = "10.0.16.0/21"
    }
  }
}

run "additive_entry_reaches_only_its_vpc" {
  command = plan

  assert {
    condition     = toset(keys(output.data.vpc_endpoint["main"].endpoint_map)) == toset(["dynamodb", "ecr.dkr", "s3"])
    error_message = "main must get the default gateway endpoints and its additive ecr.dkr."
  }

  assert {
    condition     = output.data.vpc_endpoint["main"].endpoint_map["ecr.dkr"].service_name == "com.amazonaws.us-east-1.ecr.dkr"
    error_message = "main's additive ecr.dkr must plan the ecr.dkr service."
  }

  assert {
    condition     = toset(keys(output.data.vpc_endpoint["work"].endpoint_map)) == toset(["dynamodb", "s3"])
    error_message = "work sets no additive map, so it must get the default gateway endpoints alone."
  }

  assert {
    condition     = toset(keys(output.data.vpc_endpoint["own"].endpoint_map)) == toset(["sqs"])
    error_message = "A VPC's own endpoint_map must replace the defaults and its additive entries."
  }
}

run "additive_entry_merges_over_every_default" {
  command = plan

  variables {
    endpoint_map_custom_default = {
      sts = {}
    }
    endpoint_map_standard_default = {
      ssm = {}
    }
  }

  assert {
    condition     = toset(keys(output.data.vpc_endpoint["main"].endpoint_map)) == toset(["dynamodb", "ecr.dkr", "s3", "ssm", "sts"])
    error_message = "main must get every default endpoint and its additive ecr.dkr."
  }

  assert {
    condition     = toset(keys(output.data.vpc_endpoint["work"].endpoint_map)) == toset(["dynamodb", "s3", "ssm", "sts"])
    error_message = "work must get every default endpoint and no other VPC's additive entry."
  }

  assert {
    condition     = toset(keys(output.data.vpc_endpoint["own"].endpoint_map)) == toset(["sqs"])
    error_message = "A VPC's own endpoint_map must replace every default."
  }
}
