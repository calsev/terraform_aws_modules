variable "allow_cloudtrail_default" {
  type    = bool
  default = true
}

variable "allow_cognito_default" {
  type    = bool
  default = true
}

variable "allow_iam_delegation_default" {
  type    = bool
  default = true
}

variable "key_map" {
  type = map(object({
    allow_cloudtrail                           = optional(bool)
    allow_cognito                              = optional(bool)
    allow_iam_delegation                       = optional(bool)
    custom_key_store_id                        = optional(string)
    customer_master_key_spec                   = optional(string)
    deletion_window_days                       = optional(number)
    iam_policy_json                            = optional(string)
    is_enabled                                 = optional(bool)
    key_usage                                  = optional(string)
    multi_region_enabled                       = optional(bool)
    name_append                                = optional(string)
    name_include_app_fields                    = optional(bool)
    name_infix                                 = optional(bool)
    name_prefix                                = optional(string)
    name_prepend                               = optional(string)
    name_suffix                                = optional(string)
    policy_access_list                         = optional(list(string))
    policy_lockout_safety_check_bypass_enabled = optional(bool)
    policy_name_append                         = optional(string)
    rotation_period_days                       = optional(number)
    ses_sns_topic_arn                          = optional(string)
    xks_key_id                                 = optional(string)
  }))
}

variable "key_custom_key_store_id_default" {
  type    = string
  default = null
}

variable "key_customer_master_key_spec_default" {
  type    = string
  default = "SYMMETRIC_DEFAULT"
  validation {
    condition     = contains(["ECC_NIST_P256", "ECC_NIST_P384", "ECC_NIST_P521", "ECC_SECG_P256K1", "HMAC_256", "RSA_2048", "RSA_3072", "RSA_4096", "SYMMETRIC_DEFAULT"], var.key_customer_master_key_spec_default)
    error_message = "Invalid customer master key spec"
  }
}

variable "key_deletion_window_days_default" {
  type    = number
  default = 30
  validation {
    condition     = 7 <= var.key_deletion_window_days_default && var.key_deletion_window_days_default <= 30
    error_message = "Invalid deletion window days"
  }
}

variable "key_iam_policy_json_default" {
  type    = string
  default = null
}

variable "key_is_enabled_default" {
  type    = bool
  default = true
}

variable "key_key_usage_default" {
  type    = string
  default = "ENCRYPT_DECRYPT"
  validation {
    condition     = contains(["ENCRYPT_DECRYPT", "GENERATE_VERIFY_MAC", "SIGN_VERIFY"], var.key_key_usage_default)
    error_message = "Invalid key usage"
  }
}

variable "key_multi_region_enabled_default" {
  type    = bool
  default = false
}

variable "key_policy_lockout_safety_check_bypass_enabled_default" {
  type    = bool
  default = false
}

variable "key_rotation_period_days_default" {
  type        = number
  default     = 180
  description = "Set nonzero to enable rotation. A medium-severity security violation if disabled."
  validation {
    condition     = 90 <= var.key_rotation_period_days_default && var.key_rotation_period_days_default <= 2560
    error_message = "Invalid key usage"
  }
}

variable "key_xks_key_id_default" {
  type    = string
  default = null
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

variable "policy_access_list_default" {
  type = list(string)
  default = [
    "read_write",
  ]
  description = "Access variants to create as customer-managed policies. Policy documents are always returned."
}

variable "policy_name_append_default" {
  type    = string
  default = "key"
}

variable "policy_name_prefix_default" {
  type    = string
  default = ""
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
