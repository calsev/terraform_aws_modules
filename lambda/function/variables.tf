variable "alert_level_default" {
  type    = string
  default = "general_medium"
}

variable "ecr_data_map" {
  type = map(object({
    policy_map = map(object({
      iam_policy_arn = string
    }))
    repo_url = string
  }))
  default     = null
  description = "Must be provided if any function is configured with an image"
}

variable "function_map" {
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
    architecture_list                                = optional(list(string))
    code_signing_config_arn                          = optional(string)
    dead_letter_queue_enabled                        = optional(bool)
    environment_variable_map                         = optional(map(string))
    ephemeral_storage_mib                            = optional(number)
    kms_key_arn                                      = optional(string)
    layer_version_arn_list                           = optional(list(string))
    log_format                                       = optional(string)
    log_level_application                            = optional(string)
    log_level_system                                 = optional(string)
    memory_size_mib                                  = optional(number)
    name_append                                      = optional(string)
    name_include_app_fields                          = optional(bool)
    name_infix                                       = optional(bool)
    name_prefix                                      = optional(string)
    name_prepend                                     = optional(string)
    name_suffix                                      = optional(string)
    policy_access_list                               = optional(list(string))
    policy_name_append                               = optional(string)
    publish_numbered_version                         = optional(bool)
    reserved_concurrent_executions                   = optional(number)
    role_policy_attach_arn_map                       = optional(map(string))
    role_policy_create_json_map                      = optional(map(string))
    role_policy_inline_json_map                      = optional(map(string))
    role_policy_managed_name_map                     = optional(map(string))
    role_path                                        = optional(string)
    source_content_path_of_file_to_create_in_archive = optional(string)
    source_content_local_path                        = optional(string)
    source_content_string                            = optional(string)
    source_image_command                             = optional(list(string))
    source_image_entry_point                         = optional(list(string))
    source_image_repo_key                            = optional(string)
    source_image_repo_tag                            = optional(string)
    source_image_working_directory                   = optional(string)
    source_kms_key_arn                               = optional(string)
    source_package_archive_local_path                = optional(string)
    source_package_created_archive_path              = optional(string) # Defaults to the directory with .zip appended or content file parent with package.zip appended
    source_package_directory_local_path              = optional(string)
    source_package_handler                           = optional(string) # Also used for source_content
    source_package_runtime                           = optional(string)
    source_package_s3_bucket_name                    = optional(string)
    source_package_s3_object_hash                    = optional(string) # TODO: Calc for local, this for S3
    source_package_s3_object_key                     = optional(string) # Defaults to ${var.function_source_package_s3_object_key_base_default}/deployment_package_${key}zip
    source_package_s3_object_version                 = optional(number)
    source_package_snap_start_enabled                = optional(bool)
    tenant_isolation_mode                            = optional(string)
    timeout_seconds                                  = optional(number)
    tracing_mode                                     = optional(string)
    vpc_ipv6_allowed                                 = optional(bool)
    vpc_az_key_list                                  = optional(list(string))
    vpc_key                                          = optional(string)
    vpc_security_group_key_list                      = optional(list(string))
    vpc_segment_key                                  = optional(string)
  }))
}

variable "function_alarm_map_default" {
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
    lambda_error = {
      alarm_action_enabled                = null
      alarm_description                   = "Alarm when errors are high for %s"
      alarm_name                          = "Error for Lambda %s"
      alert_level                         = null
      metric_name                         = "Errors"
      metric_namespace                    = "AWS/Lambda"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 1
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Sum"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 0
    }
  }
}

variable "function_architecture_list_default" {
  type        = list(string)
  default     = ["arm64"]
  description = "Also valid is ['x86_64']"
}

variable "function_code_signing_config_arn_default" {
  type    = string
  default = null
}

variable "function_dead_letter_queue_enabled_default" {
  type    = bool
  default = true
}

variable "function_environment_variable_map_default" {
  type    = map(string)
  default = {}
}

variable "function_ephemeral_storage_mib_default" {
  type        = number
  default     = 512
  description = "Must be >= 512 if using an image or an s3 package"
}

variable "function_kms_key_arn_default" {
  type    = string
  default = null
}

variable "function_layer_version_arn_list_default" {
  type    = list(string)
  default = []
}

variable "function_log_format_default" {
  type    = string
  default = "Text"
  validation {
    condition     = contains(["JSON", "Text"], var.function_log_format_default)
    error_message = "Invalid log format"
  }
}

variable "function_log_level_application_default" {
  type        = string
  default     = "INFO"
  description = "Ignored unless log_format = JSON."
  validation {
    condition     = contains(["DEBUG", "ERROR", "FATAL", "INFO", "TRACE", "WARN"], var.function_log_level_application_default)
    error_message = "Invalid log level"
  }
}

variable "function_log_level_system_default" {
  type        = string
  default     = "INFO"
  description = "Ignored unless log_format = JSON."
  validation {
    condition     = contains(["DEBUG", "INFO", "WARN"], var.function_log_level_system_default)
    error_message = "Invalid log level"
  }
}

variable "function_memory_size_mib_default" {
  type    = number
  default = 128
}

variable "function_publish_numbered_version_default" {
  type    = bool
  default = false
}

variable "function_reserved_concurrent_executions_default" {
  type    = number
  default = -1
}

variable "function_source_content_path_of_file_to_create_in_archive_default" {
  type        = string
  default     = null
  description = "Defaults to basename of source_content_local_path"
}

variable "function_source_content_local_path_default" {
  type    = string
  default = null
}

variable "function_source_content_string_default" {
  type    = string
  default = null
}

variable "function_source_image_command_default" {
  type    = list(string)
  default = null
}

variable "function_source_image_entry_point_default" {
  type    = list(string)
  default = []
}

variable "function_source_image_repo_key_default" {
  type    = string
  default = null
}

variable "function_source_image_repo_tag_default" {
  type    = string
  default = "latest"
}

variable "function_source_image_working_directory_default" {
  type    = string
  default = null
}

variable "function_source_kms_key_arn_default" {
  type    = string
  default = null
}

variable "function_source_package_archive_local_path_default" {
  type        = string
  default     = null
  description = "Overrides a local directory or S3 object"
}

variable "function_source_package_directory_local_path_default" {
  type        = string
  default     = null
  description = "Ignored if an archive path is provided. Overrides an S3 object."
}

variable "function_source_package_handler_default" {
  type    = string
  default = null
}

variable "function_source_package_s3_object_hash_default" {
  type        = string
  default     = null
  description = "Ignored if image key is provided or an archive or directory is provided"
}

variable "function_source_package_runtime_default" {
  type        = string
  default     = null
  description = "Ignored if image key is provided. See https://docs.aws.amazon.com/lambda/latest/dg/API_CreateFunction.html#SSS-CreateFunction-request-Runtime for valid options"
}

variable "function_source_package_s3_bucket_name_default" {
  type        = string
  default     = null
  description = "If no local path is provided, the object must exist in S3. Otherwise optionally provide bucket and key to create an S3 object."
}

variable "function_source_package_s3_object_key_base_default" {
  type        = string
  default     = "lambda_function"
  description = "Used a a base path segment for default S3 paths. If no local path is provided, the object must exist in S3. Otherwise optionally provide bucket and key to create an S3 object."
}

variable "function_source_package_s3_object_version_default" {
  type        = number
  default     = null
  description = "Ignored if an archive or directory is provided"
}

variable "function_package_snap_start_enabled_default" {
  type        = bool
  default     = true
  description = "Ignored except for Java source_package_runtime"
}

variable "function_tenant_isolation_mode_default" {
  type        = string
  default     = null
  description = "Lambda permissions not supported for functions with tenancy mode specified."
  validation {
    condition     = var.function_tenant_isolation_mode_default == null ? true : contains(["PER_TENANT"], var.function_tenant_isolation_mode_default)
    error_message = "Invalid log format"
  }
}

variable "function_timeout_seconds_default" {
  type    = number
  default = 3
}

variable "function_tracing_mode_default" {
  type    = string
  default = "PassThrough"
  validation {
    condition     = contains(["Active", "PassThrough"], var.function_tracing_mode_default)
    error_message = "Invalid log format"
  }
}

variable "function_vpc_ipv6_allowed_default" {
  type        = bool
  default     = true
  description = "Ignored for functions not in VPC"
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
  default     = null
  description = "Must be provided if any function is configured in a VPC"
}

variable "log_group_class_default" {
  type    = string
  default = "STANDARD"
  validation {
    condition     = contains(["INFREQUENT_ACCESS", "STANDARD"], var.log_group_class_default)
    error_message = "Invalid log group class"
  }
}

variable "log_kms_key_id_default" {
  type    = string
  default = null
}

variable "log_retention_days_default" {
  type    = number
  default = 14
  validation {
    condition     = contains([0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.log_retention_days_default)
    error_message = "Log retention must be one of a set of allowed values"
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
    "write",
  ]
  description = "Access variants to create as customer-managed policies. Policy documents are always returned."
}

variable "policy_name_append_default" {
  type    = string
  default = ""
}

variable "policy_name_prefix_default" {
  type    = string
  default = ""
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
  default     = null
  description = "Must be provided if any function is configured in a VPC"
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
