# The real AWS provider renders the policies and makes no call: it skips every credential,
# region and account check, and nothing is applied.

provider "aws" {
  access_key                  = "test"
  region                      = "us-east-1"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
}

# For the std_maps alone, whose module looks the account up
mock_provider "aws" {
  alias = "mock"
}

run "std_dev" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "dev"
    }
    workspace = "dev"
  }
}

run "std_prd" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "prd"
    }
    workspace = "prd"
  }
}

run "std_stg" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "stg"
    }
    workspace = "stg"
  }
}

# As an authentication stack declares its signing key
run "a_signing_key_plans_as_before" {
  command = plan
  variables {
    key_map = {
      authorization_signing = {
        customer_master_key_spec = "ECC_NIST_P256"
        key_usage                = "SIGN_VERIFY"
        rotation_period_days     = 0
      }
    }
    std_map = run.std_prd.std_map
  }
  assert {
    condition = jsonencode([
      for k in [aws_kms_key.this_key["authorization_signing"]] : [k.customer_master_key_spec, k.key_usage, k.enable_key_rotation]
    ]) == jsonencode([["ECC_NIST_P256", "SIGN_VERIFY", false]])
    error_message = "The signing key must keep its settings."
  }
  assert {
    condition     = aws_kms_alias.this_alias["authorization_signing"].name == "alias/test-authorization-signing-prd-usea1"
    error_message = "The signing key must keep its alias."
  }
  assert {
    condition = jsonencode([
      for s in output.data["authorization_signing"].key_policy_doc.Statement : [s.Sid, s.Effect, s.Principal, sort(flatten([s.Action])), s.Resource, try(s.Condition, null)]
      ]) == jsonencode([
      ["EnableCloudtrailPermissions", "Allow", { Service = "cloudtrail.amazonaws.com" }, ["kms:DescribeKey", "kms:GenerateDataKey"], "*", null],
      ["EnableCognitoPermissions", "Allow", { Service = "cognito-idp.amazonaws.com" }, ["kms:Encrypt", "kms:GenerateDataKey"], "*", { StringEquals = { "aws:SourceAccount" = "123456789012" } }],
      ["EnableIamUserPermissions", "Allow", { AWS = "arn:aws:iam::123456789012:root" }, ["kms:*"], "*", null],
    ])
    error_message = "The key policy must stay as it was."
  }
  assert {
    condition     = length(setintersection(keys(output.data["authorization_signing"]), ["allow_cognito", "ses_sns_topic_arn"])) == 0
    error_message = "The outputs, which stacks record in their configs, must not gain an attribute."
  }
}

# As a backup stack declares its vault's key
run "a_backup_key_plans_as_before" {
  command = plan
  variables {
    key_map = { vault = {} }
    std_map = run.std_stg.std_map
  }
  assert {
    condition = jsonencode([
      for k in [aws_kms_key.this_key["vault"]] : [k.customer_master_key_spec, k.key_usage, k.enable_key_rotation, k.rotation_period_in_days]
    ]) == jsonencode([["SYMMETRIC_DEFAULT", "ENCRYPT_DECRYPT", true, 180]])
    error_message = "The key must keep its settings."
  }
  assert {
    condition     = jsonencode(output.data["vault"].key_policy_doc) == jsonencode(run.a_signing_key_plans_as_before.data["authorization_signing"].key_policy_doc)
    error_message = "The key policy must stay as it was."
  }
  assert {
    condition     = length(setintersection(keys(output.data["vault"]), ["allow_cognito", "ses_sns_topic_arn"])) == 0
    error_message = "The outputs, which stacks record in their configs, must not gain an attribute."
  }
}

# As an API stack declares its internal key
run "an_internal_key_plans_as_before" {
  command = plan
  variables {
    key_map = { internal = {} }
    std_map = run.std_dev.std_map
  }
  assert {
    condition = jsonencode([
      for k in [aws_kms_key.this_key["internal"]] : [k.customer_master_key_spec, k.key_usage, k.enable_key_rotation, k.rotation_period_in_days]
    ]) == jsonencode([["SYMMETRIC_DEFAULT", "ENCRYPT_DECRYPT", true, 180]])
    error_message = "The key must keep its settings."
  }
  assert {
    condition     = jsonencode(output.data["internal"].key_policy_doc) == jsonencode(run.a_signing_key_plans_as_before.data["authorization_signing"].key_policy_doc)
    error_message = "The key policy must stay as it was."
  }
  assert {
    condition     = length(setintersection(keys(output.data["internal"]), ["allow_cognito", "ses_sns_topic_arn"])) == 0
    error_message = "The outputs, which stacks record in their configs, must not gain an attribute."
  }
}

run "a_key_for_ses_events_admits_ses" {
  command = plan
  variables {
    key_map = { events = { ses_sns_topic_arn = "arn:aws:sns:us-east-1:123456789012:events" } }
    std_map = run.std_dev.std_map
  }
  assert {
    condition = jsonencode([
      for s in output.data["events"].key_policy_doc.Statement : [s.Effect, s.Principal, sort(s.Action), try(s.Condition, null)]
      if s.Sid == "EnableSesPermissions"
      ]) == jsonencode([[
        "Allow", { Service = "ses.amazonaws.com" }, ["kms:Decrypt", "kms:GenerateDataKey"],
        { StringEquals = { "kms:EncryptionContext:aws:sns:topicArn" = "arn:aws:sns:us-east-1:123456789012:events" } },
    ]])
    error_message = "The key policy must let SES encrypt messages for the configured topic."
  }
}

run "each_default_service_can_be_left_out" {
  command = plan
  variables {
    key_map = {
      no_cloudtrail = { allow_cloudtrail = false }
      no_cognito    = { allow_cognito = false }
      no_service    = { allow_cloudtrail = false, allow_cognito = false }
    }
    std_map = run.std_dev.std_map
  }
  assert {
    condition = jsonencode({
      for k, v in output.data : k => [for s in flatten([v.key_policy_doc.Statement]) : s.Sid]
      }) == jsonencode({
      no_cloudtrail = ["EnableCognitoPermissions", "EnableIamUserPermissions"]
      no_cognito    = ["EnableCloudtrailPermissions", "EnableIamUserPermissions"]
      no_service    = ["EnableIamUserPermissions"]
    })
    error_message = "A key must leave out only the services it turns off."
  }
}
