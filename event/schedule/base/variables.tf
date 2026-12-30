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

variable "name_append_default" {
  type        = string
  default     = "schedule"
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

variable "role_policy_attach_arn_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_create_json_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_inline_json_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_managed_name_map_default" {
  type        = map(string)
  default     = {}
  description = "The short identifier of the managed policy, the part after 'arn:<iam_partition>:iam::aws:policy/'"
}

variable "role_path_default" {
  type    = string
  default = null
}

variable "schedule_map" {
  type = map(object({
    action_after_completion      = optional(string)
    dead_letter_queue_enabled    = optional(bool)
    description                  = optional(string)
    end_date                     = optional(string)
    flexible_window_minutes      = optional(number)
    group_name                   = optional(string)
    input                        = optional(string)
    is_enabled                   = optional(bool)
    name_append                  = optional(string)
    name_include_app_fields      = optional(bool)
    name_infix                   = optional(bool)
    name_prefix                  = optional(string)
    name_prepend                 = optional(string)
    name_suffix                  = optional(string)
    retry_attempts               = optional(number)
    retry_max_event_age_seconds  = optional(number)
    role_policy_attach_arn_map   = optional(map(string))
    role_policy_create_json_map  = optional(map(string))
    role_policy_inline_json_map  = optional(map(string))
    role_policy_managed_name_map = optional(map(string))
    role_path                    = optional(string)
    schedule_expression          = optional(string)
    schedule_timezone            = optional(string)
    start_date                   = optional(string)
    target_arn                   = optional(string)
  }))
}

variable "schedule_action_after_completion_default" {
  type        = string
  default     = "NONE"
  description = "DELETE removes a one-time at() schedule after it runs"
  validation {
    condition     = contains(["DELETE", "NONE"], var.schedule_action_after_completion_default)
    error_message = "Must be DELETE or NONE"
  }
}

variable "schedule_dead_letter_queue_enabled_default" {
  type    = bool
  default = true
}

variable "schedule_description_default" {
  type    = string
  default = null
}

variable "schedule_end_date_default" {
  type        = string
  default     = null
  description = "UTC, RFC 3339 (2030-01-01T00:00:00Z)"
}

variable "schedule_expression_default" {
  type        = string
  default     = null
  description = "at(yyyy-mm-ddThh:mm:ss), rate(value unit) or cron(fields); one is required"
}

variable "schedule_flexible_window_minutes_default" {
  type        = number
  default     = null
  description = "If set, Scheduler may invoke the target up to this many minutes after the scheduled time (1-1440); null invokes it on time"
}

variable "schedule_group_name_default" {
  type        = string
  default     = "default"
  description = "A group from event/schedule/group, or the account's default group"
}

variable "schedule_input_default" {
  type        = string
  default     = null
  description = "The JSON text the target receives. For a universal target (arn:aws:scheduler:::aws-sdk:<service>:<action>), the API request"
}

variable "schedule_is_enabled_default" {
  type    = bool
  default = true
}

variable "schedule_retry_attempts_default" {
  type        = number
  default     = null
  description = "Retries of a failed invocation (0-185); null keeps Scheduler's default (185 within 24 hours)"
}

variable "schedule_retry_max_event_age_seconds_default" {
  type        = number
  default     = 86400
  description = "How long Scheduler keeps retrying (60-86400). Used only with retry attempts"
}

variable "schedule_start_date_default" {
  type        = string
  default     = null
  description = "UTC, RFC 3339 (2030-01-01T00:00:00Z)"
}

variable "schedule_target_arn_default" {
  type        = string
  default     = null
  description = "A templated target (Lambda, SQS, SNS, Step Functions, CodePipeline ...) or a universal target arn:aws:scheduler:::aws-sdk:<service>:<action>"
}

variable "schedule_timezone_default" {
  type        = string
  default     = "UTC"
  description = "The IANA time zone that cron and at() expressions use (America/New_York)"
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
