# Lambda triggers whose ARNs are unknown at plan time (the Lambda is created in the same
# apply) must still plan: permissions are keyed on trigger names, not on ARN nullness.

mock_provider "aws" {}

variables {
  pool_lambda_trigger_map_default = {}
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "data-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
}

run "default_and_pool_triggers_merge" {
  command = plan
  module {
    source = "./tests/unknown_arn"
  }
  variables {
    pool_lambda_trigger_map_default = {
      custom_message = "arn:aws:lambda:us-east-1:123456789012:function:message"
    }
    pool_map = {
      mixed = {
        lambda_trigger_map = { pre_sign_up = "unknown" }
      }
      override = {
        lambda_trigger_map = { custom_message = "arn:aws:lambda:us-east-1:123456789012:function:override" }
      }
    }
  }

  assert {
    condition     = keys(output.data["mixed"].lambda_permission) == ["custom_message", "pre_sign_up"]
    error_message = "A pool must get a permission for each default and pool trigger, even with an unknown ARN."
  }
  assert {
    condition     = output.data["mixed"].lambda_permission["custom_message"].lambda_arn == "arn:aws:lambda:us-east-1:123456789012:function:message"
    error_message = "A default trigger must keep its ARN."
  }
  assert {
    condition     = output.data["mixed"].lambda_permission["custom_message"].name_effective == "cognito_mixed_data-test-custom-message-dev-usea1" && output.data["mixed"].lambda_permission["pre_sign_up"].name_effective == "cognito_mixed_data-test-pre-sign-up-dev-usea1"
    error_message = "Each permission's statement id must be the planned name for its pool and trigger."
  }
  assert {
    condition     = keys(output.data["override"].lambda_permission) == ["custom_message"]
    error_message = "A pool trigger must replace the default for the same trigger, not add a permission."
  }
  assert {
    condition     = output.data["override"].lambda_arn_custom_message == "arn:aws:lambda:us-east-1:123456789012:function:override" && output.data["override"].lambda_permission["custom_message"].lambda_arn == "arn:aws:lambda:us-east-1:123456789012:function:override" && output.lambda_config["override"][0].custom_message == "arn:aws:lambda:us-east-1:123456789012:function:override"
    error_message = "A pool trigger must override the default ARN in data, the permission and the pool."
  }
  assert {
    condition     = output.data["mixed"].lambda_trigger_map["custom_message"] == "arn:aws:lambda:us-east-1:123456789012:function:message" && output.data["mixed"].lambda_arn_custom_sms_sender == null
    error_message = "data must carry the effective trigger map and null for absent triggers."
  }
}

run "pool_lambda_config_is_planned" {
  command = plan
  module {
    source = "./tests/unknown_arn"
  }
  variables {
    pool_map = {
      kms_only = {
        lambda_kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/kms-only"
      }
      none = {}
      sender = {
        lambda_kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/sender"
        lambda_trigger_map = { custom_sms_sender = "unknown" }
      }
      unknown_only = {
        lambda_trigger_map = { define_auth_challenge = "unknown" }
      }
    }
  }

  assert {
    condition     = length(output.lambda_config["unknown_only"]) == 1 && keys(output.data["unknown_only"].lambda_permission) == ["define_auth_challenge"]
    error_message = "A pool whose only Lambda input is a trigger with an unknown ARN must plan lambda_config and its permission."
  }
  assert {
    condition     = length(output.lambda_config["sender"][0].custom_sms_sender) == 1 && output.lambda_config["sender"][0].kms_key_id == "arn:aws:kms:us-east-1:123456789012:key/sender"
    error_message = "A custom sender with an unknown ARN must plan its nested block, with the KMS key."
  }
  assert {
    condition     = length(output.lambda_config["sender"][0].custom_email_sender) == 0
    error_message = "An absent custom sender must not plan its nested block."
  }
  assert {
    condition     = length(output.lambda_config["kms_only"]) == 1 && output.lambda_config["kms_only"][0].kms_key_id == "arn:aws:kms:us-east-1:123456789012:key/kms-only" && output.data["kms_only"].lambda_permission == {}
    error_message = "A pool with only a KMS key must plan lambda_config with that key and no permissions."
  }
  assert {
    condition     = length(output.lambda_config["none"]) == 0 && !output.data["none"].lambda_has_config
    error_message = "A pool with no triggers and no KMS key must not plan lambda_config."
  }
}

run "pool_trigger_name_must_be_valid" {
  command = plan
  variables {
    cdn_global_data                      = { domain_cert_map = {} }
    dns_data                             = { domain_to_dns_zone_map = {}, domain_to_sd_zone_map = {}, region_domain_cert_map = {} }
    pool_email_from_display_name_default = "Test"
    pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } }
    pool_map = {
      bad = {
        lambda_trigger_map = { pre_signup = "arn:aws:lambda:us-east-1:123456789012:function:typo" }
      }
    }
  }
  expect_failures = [var.pool_map]
}

run "default_trigger_must_not_be_null" {
  command = plan
  variables {
    cdn_global_data                      = { domain_cert_map = {} }
    dns_data                             = { domain_to_dns_zone_map = {}, domain_to_sd_zone_map = {}, region_domain_cert_map = {} }
    pool_email_from_display_name_default = "Test"
    pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } }
    pool_lambda_trigger_map_default      = { custom_message = null }
    pool_map                             = { example = {} }
  }
  expect_failures = [var.pool_lambda_trigger_map_default]
}

# The version is an attribute of the trigger, so the versioned configuration and the permission
# both use the trigger's ARN.
run "pre_token_generation_version" {
  command = plan
  module {
    source = "./tests/unknown_arn"
  }
  variables {
    pool_map = {
      unversioned = {
        lambda_trigger_map = { pre_token_generation = "arn:aws:lambda:us-east-1:123456789012:function:token" }
      }
      versioned = {
        lambda_pre_token_generation_version = "V2_0"
        lambda_trigger_map                  = { pre_token_generation = "arn:aws:lambda:us-east-1:123456789012:function:token" }
      }
      versioned_unknown = {
        lambda_pre_token_generation_version = "V3_0"
        lambda_trigger_map                  = { pre_token_generation = "unknown" }
      }
    }
  }

  assert {
    condition     = output.lambda_config["unversioned"][0].pre_token_generation == "arn:aws:lambda:us-east-1:123456789012:function:token" && length(output.lambda_config["unversioned"][0].pre_token_generation_config) == 0
    error_message = "A trigger without a version must plan its ARN alone."
  }
  assert {
    condition     = output.lambda_config["versioned"][0].pre_token_generation_config[0].lambda_version == "V2_0" && output.lambda_config["versioned"][0].pre_token_generation_config[0].lambda_arn == "arn:aws:lambda:us-east-1:123456789012:function:token" && output.lambda_config["versioned"][0].pre_token_generation == "arn:aws:lambda:us-east-1:123456789012:function:token"
    error_message = "A versioned trigger must plan its version with its ARN."
  }
  assert {
    condition     = output.data["versioned"].lambda_permission["pre_token_generation"].lambda_arn == "arn:aws:lambda:us-east-1:123456789012:function:token"
    error_message = "A versioned trigger must get a permission for its ARN."
  }
  assert {
    condition     = output.lambda_config["versioned_unknown"][0].pre_token_generation_config[0].lambda_version == "V3_0" && keys(output.data["versioned_unknown"].lambda_permission) == ["pre_token_generation"]
    error_message = "A versioned trigger with an unknown ARN must plan its version and its permission."
  }
}

run "pre_token_generation_version_needs_the_trigger" {
  command = plan
  variables {
    cdn_global_data                      = { domain_cert_map = {} }
    dns_data                             = { domain_to_dns_zone_map = {}, domain_to_sd_zone_map = {}, region_domain_cert_map = {} }
    pool_email_from_display_name_default = "Test"
    pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } }
    pool_map                             = { example = { lambda_pre_token_generation_version = "V2_0" } }
  }
  expect_failures = [aws_cognito_user_pool.this_pool]
}
