variable "batch_cluster_data" {
  type = map(object({
    instance_allocation_type = string
    instance_type_memory_gib = optional(number)
    instance_type_num_gpu    = optional(number)
    instance_type_num_vcpu   = optional(number)
  }))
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

variable "job_map" {
  # Failure alerts are shared. Configure resource exclusions in the monitoring stack.
  type = map(object({
    batch_cluster_key = optional(string)
    command_list      = optional(list(string))
    # Shared Batch consumable resources (counters, from a standalone
    # modules/batch/counter) the job holds while it runs, keyed by a name of the
    # caller's choosing, except "own" is reserved when counter_total is set. A job
    # with any counter is created through awscc (see main.tf).
    consumable_resource_map = optional(map(object({
      arn      = string
      quantity = optional(number, 1)
    })))
    # The job's own counter: the module creates a counter named like the job, with this
    # total, and the job holds one unit of it while it runs, so at most counter_total
    # of the job run at once. The counter is in the job's data (counter). A job waiting
    # for a unit does not hold up other jobs in its queue.
    counter_total = optional(number)
    entry_point   = optional(list(string))
    efs_volume_map = optional(map(object({
      authorization_access_point_id = optional(string)
      authorization_iam_enabled     = optional(bool)
      file_system_id                = optional(string)
      root_directory                = optional(string)
      transit_encryption_enabled    = optional(bool)
      transit_encryption_port       = optional(string)
    })))
    environment_map = optional(map(string))
    host_volume_map = optional(map(object({
      host_path = string
    })))
    iam_role_arn_job_execution = optional(string)
    image_id                   = optional(string)
    # CloudWatch log group for the job's awslogs output; null keeps Batch's default
    # (/aws/batch/job).
    log_group_name = optional(string)
    image_tag      = optional(string)
    mount_map = optional(map(object({
      container_path = string
      read_only      = optional(bool, false)
      volume_key     = optional(string)
    })))
    parameter_map                = optional(map(string))
    privileged                   = optional(bool)
    resource_memory_gib          = optional(number)
    resource_memory_host_gib     = optional(number)
    resource_memory_shared_gib   = optional(number)
    resource_num_gpu             = optional(number)
    resource_num_vcpu            = optional(number)
    retry_attempts               = optional(number)
    role_policy_attach_arn_map   = optional(map(string))
    role_policy_create_json_map  = optional(map(string))
    role_policy_inline_json_map  = optional(map(string))
    role_policy_managed_name_map = optional(map(string))
    role_path                    = optional(string)
    secret_map                   = optional(map(string))
    timeout_seconds              = optional(number)
    ulimit_map = optional(map(object({
      hard_limit = number
      soft_limit = number
    })))
    username = optional(string)
  }))
  validation {
    condition = alltrue([
      for v in values(var.job_map) : v.retry_attempts == null ? true : v.retry_attempts >= 1 && v.retry_attempts <= 10 && floor(v.retry_attempts) == v.retry_attempts
    ])
    error_message = "Each job's retry attempts must be a whole number 1-10"
  }
}

variable "job_batch_cluster_key_default" {
  type        = string
  default     = null
  description = "Defaults to job key"
}

variable "job_command_list_default" {
  type    = list(string)
  default = ["echo Hello World!"]
}

variable "job_counter_total_default" {
  type        = number
  default     = null
  description = "The total of the own counter of every job that does not set counter_total; null gives such jobs no own counter"
}

variable "job_consumable_resource_map_default" {
  type = map(object({
    arn      = string
    quantity = optional(number, 1)
  }))
  default     = {}
  description = "Shared counters for jobs that do not set consumable_resource_map; key own is reserved for jobs with an embedded counter, including through job_counter_total_default"
}

variable "job_efs_volume_map_default" {
  type = map(object({
    authorization_access_point_id = optional(string)
    authorization_iam_enabled     = optional(bool)
    file_system_id                = optional(string)
    root_directory                = optional(string)
    transit_encryption_enabled    = optional(bool)
    transit_encryption_port       = optional(number)
  }))
  default = {}
}

variable "job_efs_authorization_access_point_id_default" {
  type    = string
  default = null
}

variable "job_efs_authorization_iam_enabled_default" {
  type        = bool
  default     = true
  description = "Requires transit encryption"
}

variable "job_efs_file_system_id_default" {
  type    = string
  default = null
}

variable "job_efs_root_directory_default" {
  type        = string
  default     = "/"
  description = "Forced to root if an access point is configured"
}

variable "job_efs_transit_encryption_enabled_default" {
  type        = bool
  default     = true
  description = "Must be true if IAM is enabled"
}

variable "job_efs_transit_encryption_port_default" {
  type    = number
  default = null
}

variable "job_entry_point_default" {
  type        = list(string)
  default     = ["/bin/bash", "-cex"]
  description = "The entry point of the container"
}

variable "job_environment_map_default" {
  type    = map(string)
  default = {}
}

variable "job_host_volume_map_default" {
  type = map(object({
    host_path = string
  }))
  default = {}
}

variable "job_iam_role_arn_job_execution_default" {
  type        = string
  default     = null
  description = "By default, the job execution role is the basic role from IAM data. This overrides the default."
}

variable "job_image_id_default" {
  type    = string
  default = "public.ecr.aws/ubuntu/ubuntu"
}

variable "job_image_tag_default" {
  type    = string
  default = "22.04"
}

variable "job_log_group_name_default" {
  type        = string
  default     = null
  description = "Log group for awslogs; null for Batch's default /aws/batch/job"
}

variable "job_mount_map_default" {
  type = map(object({
    container_path = string
    read_only      = optional(bool, false)
    volume_key     = optional(string) # Defaults to mount key
  }))
  default = {}
}

variable "job_parameter_map_default" {
  type    = map(string)
  default = {}
}

variable "job_privileged_default" {
  type    = bool
  default = false
}

variable "job_resource_memory_gib_default" {
  type        = number
  default     = null
  description = "Defaults to instance type memory - host memory - shared memory"
}

variable "job_resource_memory_host_gib_default" {
  type        = number
  default     = null
  description = "Memory remaining for host OS. Defaults to 13/32 + Instance memory / 64 for EC2, ignored for Fargate"
}

variable "job_resource_memory_shared_gib_default" {
  type        = number
  default     = 0.125
  description = "Ignored for Fargate"
}

variable "job_resource_num_gpu_default" {
  type        = number
  default     = null
  description = "Defaults to instance type GPUs"
}

variable "job_resource_num_vcpu_default" {
  type        = number
  default     = null
  description = "Defaults to instance type CPUs"
}

variable "job_retry_attempts_default" {
  type        = number
  default     = null
  description = "Total attempts (1-10) before Batch marks the job FAILED. Null for no retry strategy (one attempt)."
  validation {
    condition     = var.job_retry_attempts_default == null ? true : var.job_retry_attempts_default >= 1 && var.job_retry_attempts_default <= 10
    error_message = "Retry attempts must be 1-10"
  }
}

variable "job_secret_map_default" {
  type    = map(string)
  default = {}
}

variable "job_timeout_seconds_default" {
  type        = number
  default     = null
  description = "Attempt duration after which Batch terminates the job and marks it FAILED. Null for no timeout. Minimum 60."
}

variable "job_ulimit_map_default" {
  type = map(object({
    hard_limit = number
    soft_limit = number
  }))
  default = {}
}

variable "job_username_default" {
  type    = string
  default = "ubuntu"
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
