variable "alert_level_default" {
  type    = string
  default = "general_medium"
}

variable "elb_target_data_map" {
  type = map(object({
    target_group_arn = string
  }))
  default     = null
  description = "Must be provided if any ASG has an attached ELB"
}

variable "group_map" {
  type = map(object({
    alarm_map = optional(map(object({
      alarm_action_enabled                = optional(bool)
      alarm_datapoints_to_trigger         = optional(number)
      alarm_description                   = string # Human-friendly description
      alarm_missing_data_treatment        = optional(string)
      alarm_name                          = string # Human-friendly name
      alert_level                         = optional(string)
      metric_name                         = optional(string)
      metric_namespace                    = optional(string)
      statistic_comparison_operator       = optional(string)
      statistic_evaluation_period_count   = optional(number)
      statistic_evaluation_period_seconds = optional(number)
      statistic_for_metric                = optional(string)
      statistic_threshold_percentile      = optional(number)
      statistic_threshold_value           = optional(number)
    })))
    auto_scaling_iam_role_arn_service_linked    = optional(string)
    auto_scaling_num_instances_max              = optional(number)
    auto_scaling_num_instances_min              = optional(number)
    auto_scaling_protect_from_scale_in          = optional(bool)
    elb_target_group_key_list                   = optional(list(string))
    health_check_type                           = optional(string)
    instance_lifetime_max_hours                 = optional(number)
    instance_maintenance_max_healthy_percentage = optional(number)
    instance_maintenance_min_healthy_percentage = optional(number)
    instance_refresh_max_healthy_percentage     = optional(number)
    instance_refresh_min_healthy_percentage     = optional(number)
    instance_refresh_protected_instance_enabled = optional(bool)
    launch_template_id                          = optional(string)
    name_append                                 = optional(string)
    name_include_app_fields                     = optional(bool)
    name_infix                                  = optional(bool)
    name_prefix                                 = optional(string)
    name_prepend                                = optional(string)
    name_suffix                                 = optional(string)
    placement_group_id                          = optional(string)
    suspended_processes                         = optional(list(string))
    vpc_az_key_list                             = optional(list(string))
    vpc_key                                     = optional(string)
    vpc_security_group_key_list                 = optional(list(string))
    vpc_segment_key                             = optional(string)
  }))
}

variable "group_alarm_map_default" {
  type = map(object({
    alarm_action_enabled                = optional(bool)
    alarm_datapoints_to_trigger         = optional(number)
    alarm_description                   = string # Human-friendly description
    alarm_missing_data_treatment        = optional(string)
    alarm_name                          = string # Human-friendly name
    alert_level                         = optional(string)
    metric_name                         = optional(string)
    metric_namespace                    = optional(string)
    statistic_comparison_operator       = optional(string)
    statistic_evaluation_period_count   = optional(number)
    statistic_evaluation_period_seconds = optional(number)
    statistic_for_metric                = optional(string)
    statistic_threshold_percentile      = optional(number)
    statistic_threshold_value           = optional(number)
  }))
  default = {
    cpu_utilization = {
      alarm_action_enabled                = null
      alarm_description                   = "Alarm when CPU utilization is high for asg %s"
      alarm_name                          = "CPU Usage for %s"
      alert_level                         = null
      metric_name                         = "CPUUtilization"
      metric_namespace                    = "AWS/EC2"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 2
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Average"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 80
    }
  }
}

variable "group_auto_scaling_iam_role_arn_service_linked_default" {
  type    = string
  default = null
}

variable "group_auto_scaling_num_instances_max_default" {
  type    = number
  default = 1
}

variable "group_auto_scaling_num_instances_min_default" {
  type    = number
  default = 0
}

variable "group_auto_scaling_protect_from_scale_in_default" {
  type        = bool
  default     = false
  description = "Prevents instance cycling and overrides ECS delegation. Sticks to instances once created, so enable with caution."
}

variable "group_elb_target_group_key_list_default" {
  type        = list(string)
  default     = []
  description = "This value is typically used with instance auto scaling. For ECS the target group is attached to the service."
}

variable "group_health_check_type_default" {
  type        = string
  default     = null
  description = "Defaults to EC2 if no target is attached, otherwise ELB. Must be set to ELB manually for any service attached to an ELB."
  validation {
    condition     = var.group_health_check_type_default == null ? true : contains(["EC2", "ELB"], var.group_health_check_type_default)
    error_message = "Invalid health check type"
  }
}

variable "group_instance_lifetime_max_hours_default" {
  type        = number
  default     = 0
  description = "Set nonzero to enable automatic cycling"
}

variable "group_instance_maintenance_max_healthy_percentage_default" {
  type    = number
  default = 200
  validation {
    condition     = 100 <= var.group_instance_maintenance_max_healthy_percentage_default && var.group_instance_maintenance_max_healthy_percentage_default <= 200
    error_message = "Invalid healthy percentage"
  }
}

variable "group_instance_maintenance_min_healthy_percentage_default" {
  type    = number
  default = 100
}

variable "group_instance_refresh_max_healthy_percentage_default" {
  type    = number
  default = 200
  validation {
    condition     = 100 <= var.group_instance_refresh_max_healthy_percentage_default && var.group_instance_refresh_max_healthy_percentage_default <= 200
    error_message = "Invalid healthy percentage"
  }
}

variable "group_instance_refresh_min_healthy_percentage_default" {
  type    = number
  default = 100
}

variable "group_instance_refresh_protected_instance_enabled_default" {
  type        = bool
  default     = true
  description = "Allows autonomous auto scale-in actions such as instance rotation."
}

variable "group_launch_template_id_default" {
  type    = string
  default = null
}

variable "group_placement_group_id_default" {
  type    = string
  default = null
}

variable "group_suspended_processes_default" {
  type    = list(string)
  default = []
  validation {
    condition = length(setsubtract(var.group_suspended_processes_default, [
      "AddToLoadBalancer",
      "AlarmNotification",
      "AZRebalance",
      "HealthCheck",
      "InstanceRefresh",
      "Launch",
      "ReplaceUnhealthy",
      "ScheduledActions",
      "Terminate",
    ])) == 0
    error_message = "Invalid suspended processes"
  }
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

variable "name_append_default" {
  type        = string
  default     = ""
  description = "Appended after key"
}

variable "name_include_app_fields_default" {
  type        = bool
  default     = false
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

variable "vpc_az_key_list_default" {
  type = list(string)
  default = [
    "a",
    "b",
  ]
}

variable "vpc_data_map" {
  type = map(object({
    name_simple           = string
    security_group_id_map = map(string)
    segment_map = map(object({
      route_public  = bool
      subnet_id_map = map(string)
      subnet_map = map(object({
        availability_zone_name = string
      }))
    }))
    vpc_assign_ipv6_cidr = bool
    vpc_cidr_block       = string
    vpc_id               = string
    vpc_ipv6_cidr_block  = string
  }))
}

variable "vpc_key_default" {
  type    = string
  default = null
}

variable "vpc_security_group_key_list_default" {
  type = list(string)
  default = [
    "world_all_out",
  ]
}

variable "vpc_segment_key_default" {
  type    = string
  default = "internal"
}
