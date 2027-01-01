variable "cdn_global_data" {
  type = object({
    domain_cert_map = map(object({
      certificate_arn = string
      name_simple     = string
    }))
  })
}

variable "client_access_token_validity_minutes_default" {
  type    = number
  default = 60
}

variable "client_auth_session_validity_minutes_default" {
  type    = number
  default = 3
}

variable "client_explicit_auth_flow_list_default" {
  type = list(string)
  default = [
    "ALLOW_REFRESH_TOKEN_AUTH",
    "ALLOW_USER_PASSWORD_AUTH",
    "ALLOW_USER_SRP_AUTH",
  ]
  validation {
    condition     = length(setsubtract(toset(var.client_explicit_auth_flow_list_default), toset(["ADMIN_NO_SRP_AUTH", "ALLOW_ADMIN_USER_PASSWORD_AUTH", "ALLOW_CUSTOM_AUTH", "ALLOW_REFRESH_TOKEN_AUTH", "ALLOW_USER_PASSWORD_AUTH", "ALLOW_USER_SRP_AUTH", "ALLOW_USER_AUTH", "CUSTOM_AUTH_FLOW_ONLY", "USER_PASSWORD_AUTH"]))) == 0
    error_message = "Invalid auth flows"
  }
}

variable "client_generate_secret_default" {
  type        = bool
  default     = false
  description = "Disallows implicit grant flow (Amplify). Required for enable_propagate_additional_user_context_data and ELB integration."
}

variable "client_id_token_validity_minutes_default" {
  type    = number
  default = 60
}

variable "client_logout_url_list_default" {
  type    = list(string)
  default = []
}

variable "client_oath_flow_allowed_list_default" {
  type    = list(string)
  default = ["code", "implicit"]
  validation {
    condition     = length(setsubtract(toset(var.client_oath_flow_allowed_list_default), toset(["client_credentials", "code", "implicit"]))) == 0
    error_message = "Invalid auth flows"
  }
}

variable "client_refresh_token_rotation_enabled_default" {
  type    = bool
  default = true
}

variable "client_refresh_token_validity_hours_default" {
  type    = number
  default = 30
}

variable "dns_data" {
  type = object({
    domain_to_dns_zone_map = map(object({
      dns_zone_id = string
    }))
    domain_to_sd_zone_map = map(object({
      namespace_id = string
    }))
    region_domain_cert_map = map(map(object({
      certificate_arn = string
      name_simple     = string
    })))
  })
}

variable "name_append_default" {
  type        = string
  default     = ""
  description = "Appended after key"
}

variable "name_include_app_fields_default" {
  type        = bool
  default     = true
  description = "If true, standard project context will be prefixed to the name. Ignored if not name_infix."
}

variable "name_infix_default" {
  type        = bool
  default     = true
  description = "If true, standard project prefix and resource suffix will be added to the name"
}

variable "name_prefix_default" {
  type        = string
  default     = ""
  description = "Prepended before context prefix"
}

variable "name_prepend_default" {
  type        = string
  default     = ""
  description = "Prepended before key"
}

# tflint-ignore: terraform_unused_declarations
variable "name_regex_allow_list" {
  type        = list(string)
  default     = []
  description = "By default, all punctuation is replaced by -"
}

variable "name_suffix_default" {
  type        = string
  default     = ""
  description = "Appended after context suffix"
}

variable "pool_map" {
  type = map(object({
    account_recovery_admin_priority                   = optional(number)
    account_recovery_email_priority                   = optional(number)
    account_recovery_phone_priority                   = optional(number)
    advanced_security_custom_auth_mode                = optional(string)
    advanced_security_mode                            = optional(string)
    attribute_require_verification_before_update_list = optional(list(string))
    auto_verified_attributes                          = optional(list(string))
    client_app_map = optional(map(object({
      access_token_validity_minutes                     = optional(number)
      auth_session_validity_minutes                     = optional(number)
      callback_url_list                                 = optional(list(string))
      default_redirect_uri                              = optional(string)
      enable_propagate_additional_user_context_data     = optional(bool)
      enable_token_revocation                           = optional(bool)
      explicit_auth_flow_list                           = optional(list(string))
      generate_secret                                   = optional(bool)
      id_token_validity_minutes                         = optional(number)
      logout_url_list                                   = optional(list(string))
      oath_flow_allowed_list                            = optional(list(string))
      oath_flow_enabled                                 = optional(bool)
      oath_scope_list                                   = optional(list(string))
      read_attribute_list                               = optional(list(string))
      refresh_token_rotation_enabled                    = optional(bool)
      refresh_token_rotation_retry_grace_period_seconds = optional(number)
      refresh_token_validity_hours                      = optional(number)
      supported_identity_provider_list                  = optional(list(string))
      write_attribute_list                              = optional(list(string))
    })))
    deletion_protection                   = optional(bool)
    device_challenge_required_on_new      = optional(bool)
    device_only_remembered_on_user_prompt = optional(bool)
    dns_from_zone_key                     = optional(string)
    dns_subdomain_key                     = optional(string)
    email_from_address                    = optional(string)
    email_from_display_name               = optional(string)
    email_reply_to_address                = optional(string)
    email_ses_key                         = optional(string)
    group_map = optional(map(object({
      iam_role_arn            = optional(string)
      name_append             = optional(string)
      name_include_app_fields = optional(bool)
      name_infix              = optional(bool)
      name_prefix             = optional(string)
      name_prepend            = optional(string)
      name_suffix             = optional(string)
      precedence              = optional(number)
    })))
    invite_email_message_template       = optional(string)
    invite_email_subject                = optional(string)
    invite_sms_message_template         = optional(string)
    lambda_kms_key_arn                  = optional(string)
    lambda_pre_token_generation_version = optional(string)
    lambda_trigger_map                  = optional(map(string)) # Trigger name => Lambda ARN
    log_map = optional(map(object({
      event_source        = optional(string)
      log_level           = optional(string)
      cloudwatch_log_key  = optional(string)
      firehose_stream_arn = optional(string)
      s3_bucket_key       = optional(string)
    })))
    managed_login_version            = optional(number)
    mfa_configuration                = optional(string)
    mfa_email_enabled                = optional(bool)
    mfa_email_message_template       = optional(string)
    mfa_email_subject                = optional(string)
    mfa_sms_message_template         = optional(string)
    mfa_software_token_enabled       = optional(bool)
    name_append                      = optional(string)
    name_include_app_fields          = optional(bool)
    name_infix                       = optional(bool)
    name_prefix                      = optional(string)
    name_prepend                     = optional(string)
    name_suffix                      = optional(string)
    only_admin_create_user           = optional(bool)
    password_history_size            = optional(number)
    password_minimum_length          = optional(number)
    password_require_lowercase       = optional(bool)
    password_require_numbers         = optional(bool)
    password_require_symbols         = optional(bool)
    password_require_uppercase       = optional(bool)
    password_temporary_validity_days = optional(number)
    schema_map = optional(map(object({
      data_type         = optional(string)
      is_developer_only = optional(bool)
      is_mutable        = optional(bool)
      is_required       = optional(bool)
      number_value_max  = optional(number)
      number_value_min  = optional(number)
      string_length_max = optional(number)
      string_length_min = optional(number)
    })))
    sign_in_allowed_first_auth_factor_list = optional(list(string))
    sms_configuration = optional(object({
      external_id     = string
      iam_role_arn    = string
      sns_region_name = optional(string)
    }))
    tier                                  = optional(string)
    username_attribute_list               = optional(list(string))
    username_alias_attribute_list         = optional(list(string))
    username_case_sensitive               = optional(bool)
    verify_confirm_with_link              = optional(bool)
    verify_email_message_by_code_template = optional(string)
    verify_email_message_by_link_template = optional(string)
    verify_email_message_by_code_subject  = optional(string)
    verify_email_message_by_link_subject  = optional(string)
    verify_sms_message_template           = optional(string)
    web_auth_relying_party_id             = optional(string)
    web_auth_user_verification_required   = optional(string)
  }))
  validation {
    condition     = alltrue([for v in var.pool_map : v.lambda_trigger_map == null ? true : length(setsubtract(keys(v.lambda_trigger_map), ["create_auth_challenge", "custom_email_sender", "custom_message", "custom_sms_sender", "define_auth_challenge", "post_authentication", "post_confirmation", "pre_authentication", "pre_sign_up", "pre_token_generation", "user_migration", "verify_auth_challenge_response"])) == 0])
    error_message = "Trigger names must be among create_auth_challenge, custom_email_sender, custom_message, custom_sms_sender, define_auth_challenge, post_authentication, post_confirmation, pre_authentication, pre_sign_up, pre_token_generation, user_migration, verify_auth_challenge_response"
  }
  validation {
    condition     = alltrue(flatten([for v in var.pool_map : v.lambda_trigger_map == null ? [] : [for arn in values(v.lambda_trigger_map) : arn != null]]))
    error_message = "Trigger ARNs must not be null; omit the trigger instead"
  }
}

variable "pool_account_recovery_admin_priority_default" {
  type        = number
  default     = 3
  description = "Set to null to disable email recovery"
}

variable "pool_account_recovery_email_priority_default" {
  type        = number
  default     = 1
  description = "Set to null to disable email recovery"
}

variable "pool_account_recovery_phone_priority_default" {
  type        = number
  default     = 2
  description = "Set to null to disable email recovery"
}

variable "pool_advanced_security_custom_auth_mode_default" {
  type        = string
  default     = null
  description = "Threat protection for custom authentication. Null declares nothing: a mode already set on the pool stays."
  validation {
    condition     = var.pool_advanced_security_custom_auth_mode_default == null ? true : contains(["AUDIT", "ENFORCED"], var.pool_advanced_security_custom_auth_mode_default)
    error_message = "Invalid custom authentication security mode"
  }
}

variable "pool_advanced_security_mode_default" {
  type    = string
  default = "ENFORCED"
  validation {
    condition     = contains(["AUDIT", "ENFORCED", "OFF"], var.pool_advanced_security_mode_default)
    error_message = "Invalid advanced security mode"
  }
}

variable "pool_attribute_require_verification_before_update_list_default" {
  type    = list(string)
  default = ["email", ] # TODO: "phone_number"
}

variable "pool_auto_verified_attributes_default" {
  type    = list(string)
  default = ["email", ] # TODO: "phone_number"
}

variable "pool_client_app_map_default" {
  type = map(object({
    access_token_validity_minutes                     = optional(number)
    auth_session_validity_minutes                     = optional(number)
    callback_url_list                                 = optional(list(string))
    default_redirect_uri                              = optional(string)
    enable_propagate_additional_user_context_data     = optional(bool)
    enable_token_revocation                           = optional(bool)
    explicit_auth_flow_list                           = optional(list(string))
    generate_secret                                   = optional(bool)
    id_token_validity_minutes                         = optional(number)
    logout_url_list                                   = optional(list(string))
    oath_flow_allowed_list                            = optional(list(string))
    oath_flow_enabled                                 = optional(bool)
    oath_scope_list                                   = optional(list(string))
    read_attribute_list                               = optional(list(string))
    refresh_token_rotation_enabled                    = optional(bool)
    refresh_token_rotation_retry_grace_period_seconds = optional(number)
    refresh_token_validity_hours                      = optional(number)
    supported_identity_provider_list                  = optional(list(string))
    write_attribute_list                              = optional(list(string))
  }))
  default = {}
}

variable "pool_deletion_protection_default" {
  type    = bool
  default = true
}

variable "pool_device_challenge_required_on_new_default" {
  type    = bool
  default = true
}

variable "pool_device_only_remembered_on_user_prompt_default" {
  type    = bool
  default = true
}

variable "pool_dns_from_zone_key_default" {
  type    = string
  default = null
}

variable "pool_dns_subdomain_key_default" {
  type    = string
  default = "cognito"
}

variable "pool_email_from_address_default" {
  type    = string
  default = null
}

variable "pool_email_from_display_name_default" {
  type    = string
  default = null
}

variable "pool_email_reply_to_address_default" {
  type    = string
  default = null
}

variable "pool_email_ses_key_default" {
  type    = string
  default = null
}

variable "pool_group_map_default" {
  type = map(object({
    iam_role_arn  = optional(string)
    name_override = optional(string)
    precedence    = optional(number)
  }))
  default = {}
}

variable "pool_group_iam_role_arn_default" {
  type    = string
  default = null
}

variable "pool_group_precedence_default" {
  type    = number
  default = null
  validation {
    condition     = var.pool_group_precedence_default == null ? true : var.pool_group_precedence_default >= 0
    error_message = "Invalid group precedence"
  }
}

variable "pool_invite_email_message_template_default" {
  type    = string
  default = null
  validation {
    condition     = var.pool_invite_email_message_template_default == null ? true : strcontains(var.pool_invite_email_message_template_default, "{username}") && strcontains(var.pool_invite_email_message_template_default, "{####}")
    error_message = "Template must contain placeholders for username and temporary password"
  }
}

variable "pool_invite_email_subject_default" {
  type    = string
  default = null
}

variable "pool_invite_sms_message_template_default" {
  type        = string
  default     = null
  description = "Must be less than 140 characters."
  validation {
    condition     = var.pool_invite_sms_message_template_default == null ? true : strcontains(var.pool_invite_sms_message_template_default, "{username}") && strcontains(var.pool_invite_sms_message_template_default, "{####}")
    error_message = "Template must contain placeholders for username and temporary password"
  }
}

variable "pool_lambda_kms_key_arn_default" {
  type    = string
  default = null
}

variable "pool_lambda_pre_token_generation_version_default" {
  type        = string
  default     = null
  description = "Event version of the pre_token_generation trigger, whose ARN is in the trigger map. Null declares none: Cognito uses V1_0, or keeps a version already set on the pool."
  validation {
    condition     = var.pool_lambda_pre_token_generation_version_default == null ? true : contains(["V1_0", "V2_0", "V3_0"], var.pool_lambda_pre_token_generation_version_default)
    error_message = "Invalid event version"
  }
}

variable "pool_lambda_trigger_map_default" {
  type        = map(string)
  default     = {}
  description = "Trigger name => Lambda ARN. Merged under each pool's lambda_trigger_map. Keys must be literals so they are known at plan time."
  validation {
    condition     = length(setsubtract(keys(var.pool_lambda_trigger_map_default), ["create_auth_challenge", "custom_email_sender", "custom_message", "custom_sms_sender", "define_auth_challenge", "post_authentication", "post_confirmation", "pre_authentication", "pre_sign_up", "pre_token_generation", "user_migration", "verify_auth_challenge_response"])) == 0
    error_message = "Trigger names must be among create_auth_challenge, custom_email_sender, custom_message, custom_sms_sender, define_auth_challenge, post_authentication, post_confirmation, pre_authentication, pre_sign_up, pre_token_generation, user_migration, verify_auth_challenge_response"
  }
  validation {
    condition     = alltrue([for v in values(var.pool_lambda_trigger_map_default) : v != null])
    error_message = "Trigger ARNs must not be null; omit the trigger instead"
  }
}

variable "pool_log_map_default" {
  type = map(object({
    event_source        = optional(string)
    log_level           = optional(string)
    cloudwatch_log_key  = optional(string)
    firehose_stream_arn = optional(string)
    s3_bucket_key       = optional(string)
  }))
  default = {
    auth = {
      event_source        = null
      log_level           = "INFO" # No ERROR level
      cloudwatch_log_key  = "auth"
      firehose_stream_arn = null
      s3_bucket_key       = null
    }
    notification = {
      event_source        = "userNotification"
      log_level           = null
      cloudwatch_log_key  = "notification"
      firehose_stream_arn = null
      s3_bucket_key       = null
    }
  }
}

variable "pool_managed_login_version_default" {
  type        = number
  default     = null
  description = "The version of the sign-in pages on a pool's domain: 1 for the classic pages or 2 for managed login, which needs the ESSENTIALS or PLUS tier. With 2, every client of the pool gets Cognito's default style. Null declares nothing: a domain keeps its version, and a new domain gets Cognito's default. Ignored for a pool without a domain."
  validation {
    condition     = var.pool_managed_login_version_default == null ? true : contains([1, 2], var.pool_managed_login_version_default)
    error_message = "Invalid managed login version"
  }
}

variable "pool_mfa_configuration_default" {
  type        = string
  default     = "OPTIONAL"
  description = "Requires an MFA method to be configured"
  validation {
    condition     = contains(["OFF", "ON", "OPTIONAL"], var.pool_mfa_configuration_default)
    error_message = "Invalid MFA configuration"
  }
}

variable "pool_mfa_email_enabled_default" {
  type        = bool
  default     = false
  description = "Controls whether the module declares email MFA. The provider retains an existing email MFA configuration when the block is omitted."
}

variable "pool_mfa_email_message_template_default" {
  type        = string
  default     = null
  description = "Used only with email MFA enabled. Null uses Cognito's message."
  validation {
    condition     = var.pool_mfa_email_message_template_default == null ? true : strcontains(var.pool_mfa_email_message_template_default, "{####}")
    error_message = "Template must contain placeholder for code"
  }
}

variable "pool_mfa_email_subject_default" {
  type        = string
  default     = null
  description = "Used only with email MFA enabled. Null uses Cognito's subject."
}

variable "pool_mfa_sms_message_template_default" {
  type        = string
  default     = null
  description = "Must be less than 140 characters. Null uses Cognito's message."
  validation {
    condition     = var.pool_mfa_sms_message_template_default == null ? true : strcontains(var.pool_mfa_sms_message_template_default, "{####}")
    error_message = "Template must contain placeholder for code"
  }
}

variable "pool_mfa_software_token_enabled_default" {
  type    = bool
  default = true
}

variable "pool_only_admin_create_user_default" {
  type    = bool
  default = true
}

variable "pool_password_history_size_default" {
  type        = number
  default     = null
  description = "How many previous passwords a user cannot reuse"
}

variable "pool_password_minimum_length_default" {
  type    = number
  default = 16
}

variable "pool_password_require_lowercase_default" {
  type    = bool
  default = false
}

variable "pool_password_require_numbers_default" {
  type    = bool
  default = false
}

variable "pool_password_require_symbols_default" {
  type    = bool
  default = false
}

variable "pool_password_require_uppercase_default" {
  type    = bool
  default = false
}

variable "pool_password_temporary_validity_days_default" {
  type    = number
  default = 7
}

variable "pool_schema_map_default" {
  type = map(object({
    data_type         = optional(string)
    is_developer_only = optional(bool)
    is_mutable        = optional(bool)
    is_required       = optional(bool)
    number_value_max  = optional(number)
    number_value_min  = optional(number)
    string_length_max = optional(number)
    string_length_min = optional(number)
  }))
  default = {}
}

variable "pool_schema_data_type_default" {
  type    = string
  default = "String"
  validation {
    condition     = contains(["Boolean", "DateTime", "Number", "String"], var.pool_schema_data_type_default)
    error_message = "Invalid schema data type"
  }
}

variable "pool_schema_is_developer_only_default" {
  type    = bool
  default = false
}

variable "pool_schema_is_mutable_default" {
  type    = bool
  default = true
}

variable "pool_schema_is_required_default" {
  type        = bool
  default     = false
  description = "Supported only for standard attributes"
}

variable "pool_schema_number_value_max_default" {
  type    = number
  default = null
}

variable "pool_schema_number_value_min_default" {
  type    = number
  default = null
}

variable "pool_schema_string_length_max_default" {
  type    = number
  default = null
}

variable "pool_schema_string_length_min_default" {
  type    = number
  default = null
}

variable "pool_sign_in_allowed_first_auth_factor_list_default" {
  type = list(string)
  default = [
    "PASSWORD",
    "WEB_AUTHN",
  ]
  validation {
    condition     = length(setsubtract(toset(var.pool_sign_in_allowed_first_auth_factor_list_default), toset(["EMAIL_OTP", "PASSWORD", "SMS_OTP", "WEB_AUTHN"]))) == 0
    error_message = "Invalid first factors"
  }
}

variable "pool_sms_configuration_default" {
  type = object({
    external_id     = string
    iam_role_arn    = string
    sns_region_name = optional(string)
  })
  default     = null
  description = "The role Cognito assumes to send SMS, needed for SMS MFA. Null declares nothing: a configuration already set on the pool stays."
}

variable "pool_tier_default" {
  type        = string
  default     = null
  description = "Null declares nothing: the pool keeps its tier, and a new pool gets Cognito's default."
  validation {
    condition     = var.pool_tier_default == null ? true : contains(["ESSENTIALS", "LITE", "PLUS"], var.pool_tier_default)
    error_message = "Invalid tier"
  }
}

variable "pool_username_alias_attribute_list_default" {
  type    = list(string)
  default = null
}

variable "pool_username_attribute_list_default" {
  type    = list(string)
  default = null
}

variable "pool_username_case_sensitive_default" {
  type    = bool
  default = true
}

variable "pool_verify_confirm_with_link_default" {
  type    = bool
  default = false
}

variable "pool_verify_email_message_by_code_template_default" {
  type    = string
  default = null
  validation {
    condition     = var.pool_verify_email_message_by_code_template_default == null ? true : strcontains(var.pool_verify_email_message_by_code_template_default, "{####}")
    error_message = "Template must contain placeholder for code"
  }
}

variable "pool_verify_email_message_by_link_template_default" {
  type    = string
  default = null
  validation {
    condition     = var.pool_verify_email_message_by_link_template_default == null ? true : strcontains(var.pool_verify_email_message_by_link_template_default, "{##Click Here##}")
    error_message = "Template must contain placeholder for code"
  }
}

variable "pool_verify_email_message_by_code_subject_default" {
  type    = string
  default = null
}

variable "pool_verify_email_message_by_link_subject_default" {
  type    = string
  default = null
}

variable "pool_verify_sms_message_template_default" {
  type        = string
  default     = null
  description = "Must be less than 140 characters."
  validation {
    condition     = var.pool_verify_sms_message_template_default == null ? true : strcontains(var.pool_verify_sms_message_template_default, "{####}")
    error_message = "Template must contain placeholder for code"
  }
}

variable "pool_web_auth_relying_party_id_default" {
  type    = string
  default = null
}

variable "pool_web_auth_user_verification_required_default" {
  type        = bool
  default     = true
  description = "If true, user verification for web authentication (passkey) is required, rather than preferred"
}

variable "ses_data_map" {
  type = map(object({
    configuration_set_name = string
    identity_arn           = string
  }))
  default     = null
  description = "Must be provided if any pool uses SES email"
}

variable "std_map" {
  type = object({
    access_title_map               = map(string)
    aws_account_id                 = string
    aws_region_name                = string
    config_name                    = string
    env                            = string
    iam_partition                  = string
    name_replace_regex             = string
    resource_name_prefix           = string
    resource_name_suffix           = string
    service_resource_access_action = map(map(map(list(string))))
    tags                           = map(string)
  })
}
