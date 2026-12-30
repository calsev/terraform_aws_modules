variable "compute_map" {
  type = map(object({
    image_id                         = optional(string)
    instance_allocation_strategy     = optional(string)
    instance_allocation_type         = optional(string)
    instance_storage_gib             = optional(number)
    instance_type                    = optional(string)
    job_queue_enabled                = optional(bool)
    key_pair_key                     = optional(string)
    max_instances                    = optional(number)
    min_instances                    = optional(number)
    placement_group_id               = optional(string)
    update_job_termination_enabled   = optional(bool)
    update_job_timeout_minutes       = optional(number)
    user_data_command_list           = optional(list(string))
    vpc_az_key_list                  = optional(list(string))
    vpc_key                          = optional(string)
    vpc_security_group_key_list      = optional(list(string))
    vpc_segment_key                  = optional(string)
    cloudwatch_agent_metrics_enabled = optional(bool)
    monitoring_advanced_enabled      = optional(bool)
  }))
}

variable "compute_image_id_default" {
  type    = string
  default = null
}

variable "compute_instance_allocation_strategy_default" {
  type    = string
  default = "BEST_FIT"
  validation {
    condition     = contains(["BEST_FIT", "BEST_FIT_PROGRESSIVE", "SPOT_CAPACITY_OPTIMIZED", "SPOT_PRICE_CAPACITY_OPTIMIZED"], var.compute_instance_allocation_strategy_default)
    error_message = "Invalid instance allocation strategy"
  }
}

variable "compute_instance_allocation_type_default" {
  type    = string
  default = "EC2"
  validation {
    condition     = contains(["EC2", "FARGATE", "FARGATE_SPOT", "SPOT"], var.compute_instance_allocation_type_default)
    error_message = "Invalid instance allocation type"
  }
}

variable "compute_instance_storage_gib_default" {
  type    = number
  default = 30
}

variable "compute_instance_type_default" {
  type    = string
  default = null
}

variable "compute_job_queue_enabled_default" {
  type        = bool
  default     = true
  description = "If false, the compute environment gets no job queue of its own (batch_job_queue_arn is null); queues are then made separately, as with modules/batch/queue"
}

variable "compute_key_pair_key_default" {
  type    = string
  default = null
}

variable "compute_max_instances_default" {
  type        = number
  default     = 1
  description = "For Fargate this is the number of vCPUs"
}

variable "compute_min_instances_default" {
  type        = number
  default     = 0
  description = "Ignored for Fargate"
}

variable "compute_placement_group_id_default" {
  type    = string
  default = null
}

variable "compute_update_job_termination_enabled_default" {
  type    = bool
  default = false
}

variable "compute_update_job_timeout_minutes_default" {
  type    = number
  default = null
}

variable "compute_user_data_command_list_default" {
  type    = list(string)
  default = null
}

variable "iam_data" {
  type = object({
    iam_instance_profile_arn_ecs        = string
    iam_policy_arn_batch_submit_job     = string
    iam_policy_arn_ec2_associate_eip    = string
    iam_policy_arn_ec2_modify_attribute = string
    iam_policy_arn_ecr_get_token        = string
    iam_policy_arn_ecs_exec_ssm         = string
    iam_policy_arn_ecs_start_task       = string
    iam_policy_arn_ecs_task_execution   = string
    iam_policy_arn_lambda_vpc           = string
    iam_role_arn_backup_create          = string
    iam_role_arn_batch_service          = string
    iam_role_arn_batch_spot_fleet       = string
    iam_role_arn_ecs_task_execution     = string
    iam_role_arn_rds_monitor            = string
    key_pair_map = map(object({
      key_pair_name = string
    }))
  })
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
