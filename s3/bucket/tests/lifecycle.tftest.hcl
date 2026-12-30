mock_provider "aws" {
  override_during = plan

  mock_resource "aws_s3_bucket_lifecycle_configuration" {
    defaults = {
      rule = {
        expiration = {
          days                         = 0
          expired_object_delete_marker = false
        }
      }
    }
  }
}

variables {
  bucket_policy_identity_create_default = false
  bucket_policy_resource_create_default = false

  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "inf-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
}

run "delete_marker_expiration_without_days" {
  command = plan

  variables {
    bucket_map = {
      default = {}
      opt_out = { lifecycle_expiration_delete_marker = false }
    }
  }

  assert {
    condition = try(
      one(aws_s3_bucket_lifecycle_configuration.this_lifecycle["default"].rule[0].expiration).expired_object_delete_marker &&
      coalesce(one(aws_s3_bucket_lifecycle_configuration.this_lifecycle["default"].rule[0].expiration).days, 0) == 0 &&
      one(aws_s3_bucket_lifecycle_configuration.this_lifecycle["default"].rule[0].expiration).date == null,
      false,
    )
    error_message = "The default bucket must expire orphaned delete markers without expiring current versions by days or date."
  }

  assert {
    condition     = length(aws_s3_bucket_lifecycle_configuration.this_lifecycle["opt_out"].rule[0].expiration) == 0
    error_message = "A bucket with delete-marker expiration disabled and no expiration days must have no expiration action."
  }
}

run "inherited_expiration_days_take_precedence" {
  command = plan

  variables {
    bucket_lifecycle_expiration_days_default = 30
    bucket_map = {
      inherit = { lifecycle_expiration_delete_marker = true }
    }
  }

  assert {
    condition = try(
      one(aws_s3_bucket_lifecycle_configuration.this_lifecycle["inherit"].rule[0].expiration).days == 30 &&
      one(aws_s3_bucket_lifecycle_configuration.this_lifecycle["inherit"].rule[0].expiration).expired_object_delete_marker != true,
      false,
    )
    error_message = "A bucket that inherits expiration days must keep its day-based expiration, even when it enables delete-marker expiration."
  }
}
