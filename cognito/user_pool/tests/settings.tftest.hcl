# Settings a pool can declare or leave to Cognito. Declared, they reach the pool, and a pool's
# own value overrides the default. Omitted, the pool is configured as if the module had no
# input for them, and what Cognito chose stays.

mock_provider "aws" {
  mock_resource "aws_cognito_user_pool" {
    defaults = {
      user_pool_tier = "ESSENTIALS"
    }
  }
}

variables {
  cdn_global_data                      = { domain_cert_map = {} }
  dns_data                             = { domain_to_dns_zone_map = {}, domain_to_sd_zone_map = {}, region_domain_cert_map = {} }
  pool_email_from_display_name_default = "Test"
  pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } }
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

run "omitted_settings_declare_nothing" {
  command = apply # What Cognito chooses is known only after an apply
  variables {
    pool_map = { example = {} }
  }

  assert {
    condition     = aws_cognito_user_pool.this_pool["example"].user_pool_add_ons[0].advanced_security_mode == "ENFORCED"
    error_message = "Threat protection must stay enforced by default."
  }
  assert {
    condition     = length(aws_cognito_user_pool.this_pool["example"].user_pool_add_ons[0].advanced_security_additional_flows) == 0
    error_message = "Without a custom authentication mode, the pool must not declare one."
  }
  assert {
    condition     = length(aws_cognito_user_pool.this_pool["example"].email_mfa_configuration) == 0
    error_message = "Email MFA must stay off by default."
  }
  assert {
    condition     = length(aws_cognito_user_pool.this_pool["example"].sms_configuration) == 0 && aws_cognito_user_pool.this_pool["example"].sms_authentication_message == null
    error_message = "Without SMS settings, the pool must not declare any."
  }
  assert {
    condition     = aws_cognito_user_pool.this_pool["example"].password_policy[0].password_history_size == null
    error_message = "Without a password history size, the pool must not declare one."
  }
  assert {
    condition     = aws_cognito_user_pool.this_pool["example"].user_pool_tier == "ESSENTIALS"
    error_message = "Without a tier, the pool must keep the one Cognito chose."
  }
}

run "defaults_and_pool_values_reach_the_pool" {
  command = plan
  variables {
    pool_advanced_security_custom_auth_mode_default = "AUDIT"
    pool_advanced_security_mode_default             = "AUDIT"
    pool_mfa_email_enabled_default                  = true
    pool_mfa_email_message_template_default         = "Default email: {####}"
    pool_mfa_email_subject_default                  = "Default subject"
    pool_mfa_sms_message_template_default           = "Default SMS: {####}"
    pool_password_history_size_default              = 3
    pool_sms_configuration_default = {
      external_id     = "default-id"
      iam_role_arn    = "arn:aws:iam::123456789012:role/default"
      sns_region_name = "us-east-1"
    }
    pool_tier_default = "PLUS"
    pool_map = {
      inherit = {}
      own = {
        advanced_security_custom_auth_mode = "ENFORCED"
        advanced_security_mode             = "OFF"
        mfa_email_message_template         = "Own email: {####}"
        mfa_email_subject                  = "Own subject"
        mfa_sms_message_template           = "Own SMS: {####}"
        password_history_size              = 5
        sms_configuration = {
          external_id     = "own-id"
          iam_role_arn    = "arn:aws:iam::123456789012:role/own"
          sns_region_name = "us-west-2"
        }
        tier = "LITE"
      }
      omit_default_email_mfa = {
        mfa_email_enabled = false
      }
    }
  }

  assert {
    condition = {
      for k in ["inherit", "own"] : k => {
        custom_auth_mode = aws_cognito_user_pool.this_pool[k].user_pool_add_ons[0].advanced_security_additional_flows[0].custom_auth_mode
        security_mode    = aws_cognito_user_pool.this_pool[k].user_pool_add_ons[0].advanced_security_mode
      }
      } == {
      inherit = { custom_auth_mode = "AUDIT", security_mode = "AUDIT" }
      own     = { custom_auth_mode = "ENFORCED", security_mode = "OFF" }
    }
    error_message = "The threat protection modes must reach the pool, its own over the defaults."
  }
  assert {
    condition = {
      for k in ["inherit", "own"] : k => [
        aws_cognito_user_pool.this_pool[k].email_mfa_configuration[0].message,
        aws_cognito_user_pool.this_pool[k].email_mfa_configuration[0].subject,
        aws_cognito_user_pool.this_pool[k].sms_authentication_message,
      ]
      } == {
      inherit = ["Default email: {####}", "Default subject", "Default SMS: {####}"]
      own     = ["Own email: {####}", "Own subject", "Own SMS: {####}"]
    }
    error_message = "The MFA messages must reach the pool, its own over the defaults."
  }
  assert {
    condition     = length(aws_cognito_user_pool.this_pool["omit_default_email_mfa"].email_mfa_configuration) == 0
    error_message = "A pool can omit the default email MFA block."
  }
  assert {
    condition = {
      for k in ["inherit", "own"] : k => [
        aws_cognito_user_pool.this_pool[k].sms_configuration[0].external_id,
        aws_cognito_user_pool.this_pool[k].sms_configuration[0].sns_caller_arn,
        aws_cognito_user_pool.this_pool[k].sms_configuration[0].sns_region,
      ]
      } == {
      inherit = ["default-id", "arn:aws:iam::123456789012:role/default", "us-east-1"]
      own     = ["own-id", "arn:aws:iam::123456789012:role/own", "us-west-2"]
    }
    error_message = "The SMS configuration must reach the pool, its own over the default."
  }
  assert {
    condition = {
      for k in ["inherit", "own"] : k => {
        history = aws_cognito_user_pool.this_pool[k].password_policy[0].password_history_size
        tier    = aws_cognito_user_pool.this_pool[k].user_pool_tier
      }
      } == {
      inherit = { history = 3, tier = "PLUS" }
      own     = { history = 5, tier = "LITE" }
    }
    error_message = "The password history size and the tier must reach the pool, its own over the defaults."
  }
}

# CommonWell's two-factor check counts a passkey as two factors because the pool requires user
# verification. ci_cd/tests/infra/test_passkey_user_verification.py checks what the stack sets.
run "passkey_user_verification_reaches_the_pool" {
  command = plan
  variables {
    pool_web_auth_relying_party_id_default = "example.com"
    pool_map = {
      inherit = {}
      relaxed = { web_auth_user_verification_required = false }
    }
  }

  assert {
    condition     = aws_cognito_user_pool.this_pool["inherit"].web_authn_configuration[0].user_verification == "required"
    error_message = "A pool must require user verification of a passkey by default."
  }
  assert {
    condition     = aws_cognito_user_pool.this_pool["relaxed"].web_authn_configuration[0].user_verification == "preferred"
    error_message = "A pool's own user verification setting must override the default."
  }
}
