variable "alarm_ignore_poll_failure_default" {
  type        = bool
  default     = true
  description = "Ignored unless at least one alarm is specified"
}

variable "alarm_metric_name_list_default" {
  type    = list(string)
  default = []
}

variable "alarm_monitoring_enabled_default" {
  type        = bool
  default     = true
  description = "Ignored unless at least one alarm is specified"
}

variable "ci_cd_account_data" {
  type = object({
    bucket = object({
      name_effective = string
      policy = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
      })
    })
    code_star = object({
      connection = map(object({
        connection_arn = string
        policy_map = map(object({
          iam_policy_arn = string
        }))
      }))
    })
    log = object({
      log_group_name = string
      policy_map = map(object({
        iam_policy_arn = string
      }))
    })
    log_public = optional(object({ # Must be provided if any of the projects allow public access
      policy_map = map(object({
        iam_policy_arn = string
      }))
      log_group_name = string
    }))
    policy = object({
      vpc_net = object({
        iam_policy_arn = string
      })
    })
    role = object({
      build = object({
        basic = object({
          iam_role_arn = string
        })
      })
      deploy = object({
        ecs = object({
          iam_role_arn = string
        })
      })
    })
  })
}

variable "deployment_app_data_map" {
  type = map(object({
    name_effective = string
  }))
}

variable "deployment_config_data_map" {
  type = map(object({
    name_effective = string
  }))
}

variable "ecs_cluster_data_map" {
  type = map(object({
    auto_scaling_group = optional(object({
      auto_scaling_group_arn = string
    }))
    name_effective = string
  }))
}

variable "ecs_service_data_map" {
  type = map(object({
    name_effective = string
  }))
}

variable "elb_listener_data_map" {
  type = map(object({
    elb_listener_target_arn = string
  }))
  default     = null
  description = "Must be provided if any group uses blue-green deployment"
}

variable "elb_target_data_map" {
  type = map(object({
    target_group_name = string
  }))
}

variable "deployment_map" {
  # Failure alerts are shared. Configure resource exclusions in the monitoring stack.
  type = map(object({
    alarm_ignore_poll_failure           = optional(bool)
    alarm_metric_name_list              = optional(list(string))
    alarm_monitoring_enabled            = optional(bool)
    auto_rollback_enabled               = optional(bool)
    auto_rollback_event_list            = optional(list(string))
    blue_green_terminate_on_success     = optional(bool)
    blue_green_termination_wait_minutes = optional(number)
    blue_green_timeout_action           = optional(string)
    blue_green_timeout_wait_minutes     = optional(number)
    deployment_app_key                  = optional(string)
    deployment_config_key               = optional(string)
    deployment_environment_map = optional(object({
      blue = object({
        elb_listener_key     = optional(string)
        elb_target_group_key = optional(string)
      })
      green = optional(object({ # If this is included, the depoyment will use blue-green
        elb_listener_key     = optional(string)
        elb_target_group_key = optional(string)
      }))
    }))
    deployment_style_use_load_balancer = optional(bool)
    ecs_service_map = map(object({
      cluster_key = optional(string)
    }))
    name_append             = optional(string)
    name_include_app_fields = optional(bool)
    name_infix              = optional(bool)
    name_prefix             = optional(string)
    name_prepend            = optional(string)
    name_suffix             = optional(string)
    trigger_map = optional(map(object({
      event_list    = optional(list(string))
      sns_topic_arn = optional(string)
    })))
    update_new_instances = optional(bool)
  }))
}

variable "deployment_auto_rollback_enabled_default" {
  type    = string
  default = true
}

variable "deployment_auto_rollback_event_list_default" {
  type    = list(string)
  default = ["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM", "DEPLOYMENT_STOP_ON_REQUEST"]
  validation {
    condition     = length(setsubtract(toset(var.deployment_auto_rollback_event_list_default), toset(["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM", "DEPLOYMENT_STOP_ON_REQUEST"]))) == 0
    error_message = "Invalid event list"
  }
}

variable "deployment_blue_green_terminate_on_success_default" {
  type    = bool
  default = true
}

variable "deployment_blue_green_termination_wait_minutes_default" {
  type        = number
  default     = 0
  description = "Ignored unless terminate_on_success is true. No other deployment can commence during this wait."
}

variable "deployment_blue_green_timeout_action_default" {
  type        = string
  default     = "CONTINUE_DEPLOYMENT"
  description = "Set to STOP_DEPLOYMENT if something will `aws deploy continue-deployment` else CONTINUE_DEPLOYMENT"
  validation {
    condition     = contains(["CONTINUE_DEPLOYMENT", "STOP_DEPLOYMENT"], var.deployment_blue_green_timeout_action_default)
    error_message = "Invalid action"
  }
}

variable "deployment_blue_green_timeout_wait_minutes_default" {
  type        = number
  default     = 5
  description = "Ignored unless timeout action is STOP_DEPLOYMENT"
}

variable "deployment_app_key_default" {
  type        = string
  default     = null
  description = "Defaults to group key"
}

variable "deployment_config_key_default" {
  type        = string
  default     = null
  description = "Defaults to group key"
}

variable "deployment_style_use_load_balancer_default" {
  type        = bool
  default     = true
  description = "If true a target group and load balancer must be provided"
}

variable "deployment_environment_map_default" {
  type = object({
    blue = object({
      elb_listener_key     = optional(string) # Defaults to key_blue
      elb_target_group_key = optional(string) # Defaults to key_blue
    })
    green = optional(object({                 # If this is included, the depoyment will use blue-green
      elb_listener_key     = optional(string) # Defaults to key_green
      elb_target_group_key = optional(string) # Defaults to key_green
    }))
  })
  default = {
    blue  = {}
    green = {}
  }
}

variable "deployment_ecs_service_cluster_key_default" {
  type    = string
  default = null
}

variable "deployment_trigger_map_default" {
  type = map(object({
    event_list    = optional(list(string))
    sns_topic_arn = optional(string)
  }))
  default = {}
}

variable "deployment_trigger_event_list_default" {
  type    = list(string)
  default = ["DEPLOYMENT_FAILURE"]
  validation {
    condition     = length(setsubtract(toset(var.deployment_trigger_event_list_default), toset(["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM", "DEPLOYMENT_STOP_ON_REQUEST"]))) == 0
    error_message = "Invalid event list"
  }
}

variable "deployment_trigger_sns_topic_arn_default" {
  type    = string
  default = null
}

variable "deployment_update_new_instances_default" {
  type    = bool
  default = true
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
    # The monitoring stack's shared failure alert rules by family, absent until it applies them
    failure_alert = optional(map(object({
      event_rule_arn   = string
      event_target_arn = string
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
