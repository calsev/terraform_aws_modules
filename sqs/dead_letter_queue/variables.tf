variable "name_append_default" {
  type        = string
  default     = "dead_letter"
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
  type        = list(string)
  default     = []
  description = "Access variants to create as customer-managed policies. Policy documents are always returned."
}

variable "policy_name_append_default" {
  type    = string
  default = "queue"
}

variable "policy_name_prefix_default" {
  type    = string
  default = ""
}

variable "monitor_data" {
  type = object({
    alert = object({
      topic_map = map(object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        topic_arn = string
      }))
    })
    ecs_ssm_param_map = object({
      cpu = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        name_effective = string
      })
      gpu = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        name_effective = string
      })
    })
  })
}

variable "queue_map" {
  type = map(object({
    dead_letter_policy_access_list = optional(list(string))
    dead_letter_queue_enabled      = optional(bool)
    max_message_size_kib           = optional(number)
    message_retention_hours        = optional(number)
    name_append                    = optional(string)
    name_include_app_fields        = optional(bool)
    name_infix                     = optional(bool)
    name_prefix                    = optional(string)
    name_prepend                   = optional(string)
    name_suffix                    = optional(string)
  }))
}

variable "queue_enabled_default" {
  type    = bool
  default = true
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
