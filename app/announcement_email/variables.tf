variable "dead_letter_message_retention_hours" {
  type        = number
  default     = 14 * 24
  description = "Longer than message_retention_hours: a message SQS moves here keeps its original age"
  validation {
    condition     = var.dead_letter_message_retention_hours > var.message_retention_hours
    error_message = "The dead-letter queue must keep messages longer than the queue"
  }
}

variable "ip_pool_data_map" {
  type = map(object({
    name_effective = string
  }))
}

variable "ip_pool_key" {
  type = string
}

variable "message_max_receive_count" {
  type        = number
  default     = 5
  description = "Receives of a message that end without its deletion before SQS moves it to the dead-letter queue"
}

variable "message_retention_hours" {
  type    = number
  default = 7 * 24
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

variable "sender_address" {
  type        = string
  description = "SES emails a verification link to it when the identity is created, even on a verified domain"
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

variable "std_map_map" {
  type = map(object({
    std_map = object({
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
  }))
}
