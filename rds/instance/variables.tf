variable "alert_level_default" {
  type    = string
  default = "general_medium"
}

variable "engine_to_security_group_key_list" {
  type = map(list(string))
  default = {
    mysql = [
      "internal_mysql_in",
      "world_all_out",
    ]
    postgres = [
      "internal_postgres_in",
      "world_all_out",
    ]
  }
  description = "A list of engine to security group key"
}

variable "db_map" {
  type = map(object({
    active_directory_domain = optional(string)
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
    allocated_storage_gib                 = optional(number)
    allocated_storage_max_gib             = optional(number) # Set nonzero to enable storage autoscaling
    allow_major_version_upgrade           = optional(bool)
    apply_immediately                     = optional(bool)
    auto_minor_version_upgrade            = optional(bool)
    availability_zone_key                 = optional(string)
    backup_retention_period_day           = optional(number)
    backup_window_utc                     = optional(string)
    blue_green_update_enabled             = optional(bool)
    ca_cert_identifier                    = optional(string)
    character_set_name                    = optional(string)       # For Oracle and Microsoft SQL
    cloudwatch_log_export_list            = optional(list(string)) # See per-engine value here: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_instance#enabled_db_enabled_cloudwatch_log_export_defaults
    create_instance                       = optional(bool)
    copy_tags_to_snapshot                 = optional(bool)
    db_initial_name                       = optional(string)
    delete_automated_backups              = optional(bool)
    deletion_protection                   = optional(bool)
    engine                                = optional(string) # Do not spec for replica
    engine_version                        = optional(string) # Do not spec for replica; changes ignored
    final_snapshot_enabled                = optional(bool)
    final_snapshot_identifier             = optional(string) # Defaults to name_effective
    iam_database_authentication_enabled   = optional(bool)
    iam_instance_profile_arn_custom       = optional(bool)
    iam_role_name_active_directory_domain = optional(string)
    #    ignore_change_list                        = optional(list(string))
    instance_class                            = optional(string)
    instance_identifier_is_prefix             = optional(bool)
    kms_key_id                                = optional(string)
    license_model                             = optional(string) # Only for Oracle
    maintenance_window_utc                    = optional(string)
    monitoring_interval_s                     = optional(number)
    multi_az                                  = optional(bool)
    name_append                               = optional(string)
    name_include_app_fields                   = optional(bool)
    name_infix                                = optional(bool)
    name_prefix                               = optional(string)
    name_prepend                              = optional(string)
    name_suffix                               = optional(string)
    nchar_character_set_name                  = optional(string) # Oracle and MSSQL only
    network_type                              = optional(string)
    option_group_name                         = optional(string)
    password_secret_name_append               = optional(string)
    parameter_group_name                      = optional(string)
    performance_insights_kms_key_arn          = optional(string)
    performance_insights_retention_period_day = optional(number)
    port                                      = optional(number)
    provisioned_iops                          = optional(number) # Will override storage type
    publicly_accessible                       = optional(bool)
    replica_mode_for_oracle                   = optional(string)
    replicate_source_db_id                    = optional(string)
    snapshot_arn                              = optional(string)
    storage_encrypted                         = optional(bool)
    storage_throughput                        = optional(number)
    storage_type                              = optional(string)
    subnet_group_key                          = optional(string) # For read replica, only if writer in different region
    timezone_for_ms_sql                       = optional(string)
    secret_is_param                           = optional(bool)
    username                                  = optional(string)
  }))
  validation {
    condition = alltrue([
      for v in values(var.db_map) : contains(keys(var.db_instance_class_map), v.instance_class == null ? var.db_instance_class_default : v.instance_class)
    ])
    error_message = "Instance class missing from db_instance_class_map, add its memory and max_connections: ${join(", ", sort(distinct([for v in values(var.db_map) : v.instance_class == null ? var.db_instance_class_default : v.instance_class if !contains(keys(var.db_instance_class_map), v.instance_class == null ? var.db_instance_class_default : v.instance_class)])))}"
  }
}

variable "db_active_directory_domain_default" {
  type    = string
  default = null
}

variable "db_alarm_database_connections_fraction" {
  type        = number
  default     = 0.8
  description = "The database_connections alarm fires above this fraction of the instance class's max_connections (db_instance_class_map)"
}

variable "db_alarm_freeable_memory_fraction" {
  type        = number
  default     = 0.1
  description = "The freeable_memory alarm fires below the larger of this fraction of the instance class's memory (db_instance_class_map) and db_alarm_freeable_memory_min_mib"
}

variable "db_alarm_freeable_memory_min_mib" {
  type    = number
  default = 200
}

variable "db_alarm_map_default" {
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
      alarm_datapoints_to_trigger         = 2
      alarm_description                   = "Average CPU utilization of database %s stayed above 80%% in each of two consecutive five-minute periods. Check the busiest queries (CloudWatch Database Insights) and what started them, before raising the instance class."
      alarm_name                          = "CPU Usage for %s"
      alert_level                         = null
      metric_name                         = "CPUUtilization"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 2
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Average"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 80
    }
    database_connections = {
      alarm_action_enabled                = null
      alarm_datapoints_to_trigger         = 1
      alarm_description                   = "Connections to database %s neared the instance class's max_connections (by default 80%% of it). Check which clients hold the connections (pg_stat_activity) and whether one leaks them, before raising the instance class."
      alarm_name                          = "Connections for %s"
      alert_level                         = null
      metric_name                         = "DatabaseConnections"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 1
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Maximum"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = null # Computed from the instance class
    }
    disk_queue = {
      alarm_action_enabled                = null
      alarm_datapoints_to_trigger         = 2
      alarm_description                   = "Average disk queue depth of database %s stayed above 10 in each of two consecutive five-minute periods. Check the queries waiting on IO (CloudWatch Database Insights) and the volume's IOPS and throughput, before raising its provisioned IOPS."
      alarm_name                          = "Disk Queue for %s"
      alert_level                         = null
      metric_name                         = "DiskQueueDepth"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 2
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Average"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 10
    }
    freeable_memory = {
      alarm_action_enabled                = null
      alarm_datapoints_to_trigger         = 3
      alarm_description                   = "Average freeable memory of database %s stayed below the larger of a fraction of the instance class's memory and a floor (by default 10%% and 200 MiB) in each of three consecutive five-minute periods. Check for memory-heavy queries and connections (CloudWatch Database Insights), then consider a larger instance class."
      alarm_name                          = "Free Memory for %s"
      alert_level                         = null
      metric_name                         = "FreeableMemory"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "LessThanThreshold"
      statistic_evaluation_period_count   = 3
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Average"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = null # Computed from the instance class
    }
    replication_slot_lag = {
      alarm_action_enabled                = null
      alarm_datapoints_to_trigger         = 3
      alarm_description                   = "The oldest replication slot of database %s held back more than 4 GiB of WAL at least once in each of three consecutive five-minute periods. Check the slot's subscriber (pg_replication_slots); a stalled slot keeps WAL until the disk fills, so fix or drop it."
      alarm_name                          = "Replication Slot Lag for %s"
      alert_level                         = null
      metric_name                         = "OldestReplicationSlotLag"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 3
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Maximum"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 4 * 1024 * 1024 * 1024 # 4 GiB
    }
    storage_space = {
      alarm_action_enabled                = null
      alarm_datapoints_to_trigger         = 1
      alarm_description                   = "Free storage of database %s fell below the larger of a fraction of its allocated storage and a floor (by default 10%% and 3 GiB). Check what grew (tables, WAL held by a replication slot, a restore or temporary files), then raise allocated_storage_gib or allocated_storage_max_gib for the instance in its stack."
      alarm_name                          = "Storage for %s"
      alert_level                         = null
      metric_name                         = "FreeStorageSpace"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "LessThanThreshold"
      statistic_evaluation_period_count   = 1
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Minimum"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = null # Computed from the allocated storage
    }
    transaction_id_age = {
      alarm_action_enabled                = null
      alarm_datapoints_to_trigger         = 1
      alarm_description                   = "Database %s used over 1 billion transaction IDs since its oldest unfrozen transaction, half way to wraparound. Check that autovacuum keeps up and what blocks it (long transactions, replication slots, prepared transactions), then vacuum the oldest tables."
      alarm_name                          = "Transaction ID Age for %s"
      alert_level                         = null
      metric_name                         = "MaximumUsedTransactionIDs"
      metric_namespace                    = "AWS/RDS"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 1
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Maximum"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 1000000000
    }
  }
  description = <<-EOT
    The default alarms, for PostgreSQL, as are the max_connections values of db_instance_class_map; a caller of another engine must supply its own alarm_map with thresholds for that engine.
    A null statistic_threshold_value of storage_space, freeable_memory or database_connections is computed per instance: see the db_alarm_* variables.
    Every instance's class must be in db_instance_class_map whatever its alarm_map, also for a caller that sets its own thresholds or uses another engine.
  EOT
}

variable "db_alarm_storage_space_fraction" {
  type        = number
  default     = 0.1
  description = "The storage_space alarm fires below the larger of this fraction of the instance's allocated storage and db_alarm_storage_space_min_gib"
}

variable "db_alarm_storage_space_min_gib" {
  type    = number
  default = 3
}

variable "db_allocated_storage_gib_default" {
  type    = number
  default = 20
  validation {
    condition     = 20 <= var.db_allocated_storage_gib_default
    error_message = "Minimum storage is 20 GiB"
  }
}

variable "db_allocated_storage_max_gib_default" {
  type    = number
  default = 80
}

variable "db_allow_major_version_upgrade_default" {
  type    = bool
  default = false
}

variable "db_apply_immediately_default" {
  type    = bool
  default = false
}

variable "db_auto_minor_version_upgrade_default" {
  type    = bool
  default = true
}

variable "db_availability_zone_key_default" {
  type    = string
  default = "a"
}

variable "db_backup_retention_period_day_default" {
  type    = number
  default = 14
  validation {
    condition     = 0 <= var.db_backup_retention_period_day_default && var.db_backup_retention_period_day_default <= 35
    error_message = "Invalid retention period"
  }
  description = "Must be greater than zero for a replication source. A medium-severity security finding if set less than 7."
}

variable "db_backup_window_utc_default" {
  type        = string
  default     = "05:00-07:00"
  description = "Backup and maintenance windows cannot overlap. This must match backup window for a Backup plan or will conflict."
}

variable "db_blue_green_update_enabled_default" {
  type    = bool
  default = false
}

variable "db_ca_cert_identifier_default" {
  type    = string
  default = null
}

variable "db_character_set_name_default" {
  type    = string
  default = null
}

variable "db_cloudwatch_log_export_list_map_default" {
  type = map(list(string))
  default = {
    db2       = ["diag.log", "notify.log"]
    mariadb   = ["audit", "error", "general", "slowquery"]
    mysql     = ["audit", "error", "general", "slowquery"]
    oracle    = ["alert", "audit", "listener", "trace"] # oemagent
    postgres  = ["postgresql", "upgrade"]
    sqlserver = ["agent", "error"]
  }
  description = "A map of engine family to log exports. See https://docs.aws.amazon.com/securityhub/latest/userguide/rds-controls.html#rds-9"
}

variable "db_copy_tags_to_snapshot_default" {
  type    = bool
  default = true
}

variable "db_create_instance_default" {
  type        = bool
  default     = true
  description = "If false, all values will be calcualted and all resources but the instance will be created."
}

variable "db_delete_automated_backups_default" {
  type    = bool
  default = false
}

variable "db_deletion_protection_default" {
  type        = bool
  default     = true
  description = "A medium-severity security finding if disabled."
}

variable "db_engine_default" {
  type    = string
  default = null
}

variable "db_engine_version_default" {
  type    = string
  default = null
}

variable "db_iam_database_authentication_enabled_default" {
  type    = bool
  default = true
}

variable "db_iam_instance_profile_arn_custom_default" {
  type    = string
  default = null
}

variable "db_iam_role_name_active_directory_domain_default" {
  type    = string
  default = null
}

variable "db_initial_name_default" {
  type    = string
  default = null
}

variable "db_instance_class_default" {
  type    = string
  default = "db.t4g.small"
}

variable "db_instance_class_map" {
  type = map(object({
    max_connections = number
    memory_gib      = number
  }))
  default = {
    "db.t4g.medium" = {
      max_connections = 400
      memory_gib      = 4
    }
    "db.t4g.small" = {
      max_connections = 181
      memory_gib      = 2
    }
  }
  description = "Memory and max_connections of each instance class, for the freeable_memory and database_connections alarms. max_connections is the PostgreSQL RDS default, LEAST({DBInstanceClassMemory/9531392},5000), read with SHOW max_connections. Every class an instance uses must be here, whatever the instance's alarm_map (also its own thresholds or another engine): a missing class fails the plan."
}

variable "db_instance_identifier_is_prefix_default" {
  type    = bool
  default = false
}

variable "db_kms_key_id_default" {
  type    = string
  default = null
}

variable "db_license_model_default" {
  type    = string
  default = null
}

variable "db_maintenance_window_utc_default" {
  type        = string
  default     = "Sun:07:00-Sun:08:00"
  description = "Backup and maintenance windows cannot overlap"
}

variable "db_monitoring_interval_s_default" {
  type        = number
  default     = 60
  description = "The interval for collecting enhanced metrics. Set nonzero to enable enhanced metrics."
  validation {
    condition     = contains([0, 1, 5, 10, 15, 30, 60], var.db_monitoring_interval_s_default)
    error_message = "Invalid monitoring interval"
  }
}

variable "db_multi_az_default" {
  type    = bool
  default = false
}

variable "db_nchar_character_set_name_default" {
  type    = string
  default = null
}

variable "db_network_type_default" {
  type    = string
  default = "DUAL"
  validation {
    condition     = contains(["IPV4", "DUAL"], var.db_network_type_default)
    error_message = "Invalid networking type"
  }
}

variable "db_option_group_name_default" {
  type    = string
  default = null
}

variable "db_parameter_group_name_default" {
  type    = string
  default = null
}

variable "db_performance_insights_kms_key_arn_default" {
  type        = string
  default     = null
  description = "Must be null to disable performance insights"
}

variable "db_performance_insights_retention_period_day_default" {
  type        = number
  default     = 7
  description = "Must be null to disable performance insights. Up to 7 days is free."
  validation {
    condition     = contains([7, 31, 62, 93, 124, 155, 186, 217, 248, 279, 310, 341, 372, 403, 434, 465, 496, 527, 558, 589, 620, 651, 682, 713, 731], var.db_performance_insights_retention_period_day_default)
    error_message = "Invalid retention period"
  }
}

variable "db_port_default" {
  type        = number
  default     = null
  description = "Will default to engine-specific port"
}

variable "db_provisioned_iops_default" {
  type    = number
  default = null
}

variable "db_publicly_accessible_default" {
  type    = bool
  default = false
}

variable "db_replica_mode_for_oracle_default" {
  type    = string
  default = null
  validation {
    condition     = var.db_replica_mode_for_oracle_default == null ? true : contains(["mounted", "open-read-only"], var.db_replica_mode_for_oracle_default)
    error_message = "Invalid replica mode"
  }
}

variable "db_replicate_source_db_id_default" {
  type    = string
  default = null
}

variable "db_final_snapshot_enabled_default" {
  type        = bool
  default     = true
  description = "Do not spec for replica"
}

variable "db_snapshot_arn_default" {
  type    = string
  default = null
}

variable "db_storage_encrypted_default" {
  type    = bool
  default = true
}

variable "db_storage_throughput_default" {
  type    = number
  default = null
}

variable "db_storage_type_default" {
  type    = string
  default = "gp3"
}

variable "db_subnet_group_key_default" {
  type    = string
  default = null
}

variable "db_timezone_for_ms_sql_default" {
  type    = string
  default = null
}

variable "db_secret_is_param_default" {
  type        = bool
  default     = false
  description = "If true, an SSM param will be created, otherwise a SM secret"
}

variable "db_username_default" {
  type    = string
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
  default     = null
  description = "Must be provided if performance insights are enabled - they are by default"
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

variable "password_secret_name_append_default" {
  type    = string
  default = "db"
}

variable "subnet_group_map" {
  type = map(object({
    name_effective  = string
    vpc_key         = string
    vpc_segment_key = string
  }))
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
