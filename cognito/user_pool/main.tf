resource "aws_cognito_user_pool" "this_pool" {
  for_each = local.lx_map
  account_recovery_setting {
    dynamic "recovery_mechanism" {
      for_each = each.value.account_recovery_map
      content {
        name     = recovery_mechanism.key
        priority = recovery_mechanism.value
      }
    }
  }
  admin_create_user_config {
    allow_admin_create_user_only = each.value.only_admin_create_user
    invite_message_template {
      email_message = each.value.invite_email_message_template
      email_subject = each.value.invite_email_subject
      sms_message   = each.value.invite_sms_message_template
    }
  }
  alias_attributes         = each.value.username_alias_attribute_list
  auto_verified_attributes = each.value.auto_verified_attributes
  deletion_protection      = each.value.deletion_protection ? "ACTIVE" : "INACTIVE"
  device_configuration {
    challenge_required_on_new_device      = each.value.device_challenge_required_on_new
    device_only_remembered_on_user_prompt = each.value.device_only_remembered_on_user_prompt
  }
  email_configuration {
    configuration_set      = each.value.email_ses_configuration_set_name
    email_sending_account  = each.value.email_ses_key == null ? "COGNITO_DEFAULT" : "DEVELOPER"
    from_email_address     = each.value.email_from_full
    reply_to_email_address = each.value.email_reply_to_address
    source_arn             = each.value.email_ses_identity_arn
  }
  dynamic "email_mfa_configuration" {
    for_each = each.value.mfa_email_enabled ? { this = {} } : {}
    content {
      message = each.value.mfa_email_message_template
      subject = each.value.mfa_email_subject
    }
  }
  email_verification_message = null # Conflicts with verification_message_template
  email_verification_subject = null # Conflicts with verification_message_template
  dynamic "lambda_config" {
    for_each = each.value.lambda_has_config ? { this = {} } : {}
    content {
      create_auth_challenge = each.value.lambda_arn_create_auth_challenge
      dynamic "custom_email_sender" {
        for_each = contains(keys(each.value.lambda_trigger_map), "custom_email_sender") ? { this = {} } : {}
        content {
          lambda_arn     = each.value.lambda_trigger_map["custom_email_sender"]
          lambda_version = "V1_0"
        }
      }
      custom_message = each.value.lambda_arn_custom_message
      dynamic "custom_sms_sender" {
        for_each = contains(keys(each.value.lambda_trigger_map), "custom_sms_sender") ? { this = {} } : {}
        content {
          lambda_arn     = each.value.lambda_trigger_map["custom_sms_sender"]
          lambda_version = "V1_0"
        }
      }
      define_auth_challenge = each.value.lambda_arn_define_auth_challenge
      kms_key_id            = each.value.lambda_kms_key_arn
      pre_authentication    = each.value.lambda_arn_pre_authentication
      pre_sign_up           = each.value.lambda_arn_pre_sign_up
      pre_token_generation  = each.value.lambda_arn_pre_token_generation
      dynamic "pre_token_generation_config" {
        for_each = each.value.lambda_pre_token_generation_version == null ? {} : { this = {} }
        content {
          lambda_arn     = each.value.lambda_arn_pre_token_generation
          lambda_version = each.value.lambda_pre_token_generation_version
        }
      }
      post_authentication            = each.value.lambda_arn_post_authentication
      post_confirmation              = each.value.lambda_arn_post_confirmation
      user_migration                 = each.value.lambda_arn_user_migration
      verify_auth_challenge_response = each.value.lambda_arn_verify_auth_challenge_response
    }
  }
  lifecycle {
    precondition {
      condition     = each.value.lambda_pre_token_generation_version == null || contains(keys(each.value.lambda_trigger_map), "pre_token_generation")
      error_message = "Pool ${each.key} sets an event version for the pre_token_generation trigger but not the trigger"
    }
  }
  mfa_configuration = each.value.mfa_configuration
  name              = each.value.name_effective
  password_policy {
    minimum_length                   = each.value.password_minimum_length
    password_history_size            = each.value.password_history_size
    require_lowercase                = each.value.password_require_lowercase
    require_numbers                  = each.value.password_require_numbers
    require_symbols                  = each.value.password_require_symbols
    require_uppercase                = each.value.password_require_uppercase
    temporary_password_validity_days = each.value.password_temporary_validity_days
  }
  region = var.std_map.aws_region_name
  dynamic "schema" {
    for_each = each.value.schema_map
    content {
      attribute_data_type      = schema.value.data_type
      developer_only_attribute = schema.value.is_developer_only
      mutable                  = schema.value.is_mutable
      name                     = schema.key
      dynamic "number_attribute_constraints" {
        for_each = schema.value.data_type == "Number" ? { this = {} } : {}
        content {
          max_value = schema.value.number_value_max
          min_value = schema.value.number_value_min
        }
      }
      required = schema.value.is_required
      dynamic "string_attribute_constraints" {
        for_each = schema.value.data_type == "String" ? { this = {} } : {}
        content {
          max_length = schema.value.string_length_max
          min_length = schema.value.string_length_min
        }
      }
    }
  }
  sign_in_policy {
    allowed_first_auth_factors = each.value.sign_in_allowed_first_auth_factor_list
  }
  sms_authentication_message = each.value.mfa_sms_message_template
  dynamic "sms_configuration" {
    for_each = each.value.sms_configuration == null ? {} : { this = each.value.sms_configuration }
    content {
      external_id    = sms_configuration.value.external_id
      sns_caller_arn = sms_configuration.value.iam_role_arn
      sns_region     = sms_configuration.value.sns_region_name
    }
  }
  sms_verification_message = null # Conflicts with verification_message_template
  software_token_mfa_configuration {
    enabled = each.value.mfa_software_token_enabled
  }
  tags                = each.value.tags
  username_attributes = each.value.username_attribute_list
  user_attribute_update_settings {
    attributes_require_verification_before_update = each.value.attribute_require_verification_before_update_list
  }
  user_pool_add_ons {
    dynamic "advanced_security_additional_flows" {
      for_each = each.value.advanced_security_custom_auth_mode == null ? {} : { this = {} }
      content {
        custom_auth_mode = each.value.advanced_security_custom_auth_mode
      }
    }
    advanced_security_mode = each.value.advanced_security_mode
  }
  user_pool_tier = each.value.tier
  username_configuration {
    case_sensitive = each.value.username_case_sensitive
  }
  verification_message_template {
    default_email_option  = each.value.verify_confirm_with_link ? "CONFIRM_WITH_LINK" : "CONFIRM_WITH_CODE"
    email_message         = each.value.verify_email_message_by_code_template
    email_message_by_link = each.value.verify_email_message_by_link_template
    email_subject         = each.value.verify_email_message_by_code_subject
    email_subject_by_link = each.value.verify_email_message_by_link_subject
    sms_message           = each.value.verify_sms_message_template
  }
  web_authn_configuration {
    relying_party_id = each.value.web_auth_relying_party_id
    # The provider has no factor_configuration yet (hashicorp/terraform-provider-aws#48388).
    # It is set by hand: see "Passkeys count as two factors" in common/tool/docs/sign_in.md
    user_verification = each.value.web_auth_user_verification_required ? "required" : "preferred"
  }
}

module "pool_log" {
  source                          = "../../cognito/user_pool_log"
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_suffix_default             = var.name_suffix_default
  pool_log_map_default            = var.pool_log_map_default
  pool_map                        = local.create_client_map
  std_map                         = var.std_map
}

module "lambda_permission" {
  source                       = "../../lambda/permission"
  for_each                     = local.create_lambda_permission_x_map
  permission_map               = each.value
  permission_principal_default = "cognito-idp.amazonaws.com"
  std_map                      = var.std_map
}

resource "aws_cognito_user_pool_domain" "domain" {
  for_each              = local.create_domain_map
  certificate_arn       = each.value.acm_certificate_arn
  domain                = each.value.dns_from_fqdn
  managed_login_version = each.value.managed_login_version
  user_pool_id          = aws_cognito_user_pool.this_pool[each.key].id
}

module "domain_alias" {
  source                           = "../../dns/record"
  dns_data                         = var.dns_data
  record_dns_from_zone_key_default = var.pool_dns_from_zone_key_default
  record_map                       = local.create_alias_map
  std_map                          = var.std_map
}

module "pool_client" {
  source                                        = "../../cognito/client_app"
  client_access_token_validity_minutes_default  = var.client_access_token_validity_minutes_default
  client_auth_session_validity_minutes_default  = var.client_auth_session_validity_minutes_default
  client_explicit_auth_flow_list_default        = var.client_explicit_auth_flow_list_default
  client_generate_secret_default                = var.client_generate_secret_default
  client_id_token_validity_minutes_default      = var.client_id_token_validity_minutes_default
  client_logout_url_list_default                = var.client_logout_url_list_default
  client_oath_flow_allowed_list_default         = var.client_oath_flow_allowed_list_default
  client_refresh_token_rotation_enabled_default = var.client_refresh_token_rotation_enabled_default
  client_refresh_token_validity_hours_default   = var.client_refresh_token_validity_hours_default
  pool_map                                      = local.create_client_map
  std_map                                       = var.std_map
}

# Without a style, a client's managed login pages do not load
resource "aws_cognito_managed_login_branding" "client_style" {
  for_each                    = local.create_client_style_map
  client_id                   = module.pool_client.data[each.value.k_pool].client_app_map[each.value.k_client].client_app_id
  use_cognito_provided_values = true
  user_pool_id                = aws_cognito_user_pool.this_pool[each.value.k_pool].id
}

module "pool_group" {
  source                          = "../../cognito/user_group"
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_prepend_default            = var.name_prepend_default
  pool_group_map_default          = var.pool_group_map_default
  pool_group_iam_role_arn_default = var.pool_group_iam_role_arn_default
  pool_group_precedence_default   = var.pool_group_precedence_default
  pool_map                        = local.create_client_map
  std_map                         = var.std_map
}
