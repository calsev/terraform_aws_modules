module "log_group" {
  source                     = "../../cw/log_group"
  log_map                    = local.create_log_map
  log_group_class_default    = var.log_group_class_default
  log_kms_key_id_default     = var.log_kms_key_id_default
  log_retention_days_default = var.log_retention_days_default
  std_map                    = var.std_map
}

module "dead_letter_queue" {
  source       = "../../sqs/dead_letter_queue"
  monitor_data = var.monitor_data
  queue_map    = local.lx_map
  std_map      = var.std_map
}

data "archive_file" "package" {
  for_each    = local.create_archive_map
  type        = "zip"
  output_path = each.value.source_package_created_archive_path
  dynamic "source" {
    for_each = each.value.source_is_content ? { this = {} } : {}
    content {
      content  = each.value.source_content_content
      filename = each.value.source_content_path_of_file_to_create_in_archive
    }
  }
  source_dir = each.value.source_package_directory_local_path
}

resource "aws_s3_object" "package" {
  for_each    = local.create_s3_map
  bucket      = each.value.source_package_s3_bucket_name
  key         = each.value.source_package_s3_object_key
  source      = each.value.source_package_final_archive_local_path
  source_hash = local.create_hash_map[each.key]
}

resource "aws_lambda_function" "this_function" {
  for_each      = local.create_function_map
  architectures = each.value.architecture_list
  dynamic "capacity_provider_config" {
    for_each = {}
    content {
      lambda_managed_instances_capacity_provider_config {
        capacity_provider_arn                     = null
        execution_environment_memory_gib_per_vcpu = null
        per_execution_environment_max_concurrency = null
      }
    }
  }
  # code_sha256 # TODO
  code_signing_config_arn = each.value.code_signing_config_arn
  # durable_config
  dynamic "dead_letter_config" {
    for_each = each.value.dead_letter_queue_enabled ? { this = {} } : {}
    content {
      target_arn = module.dead_letter_queue.data[each.key].queue_arn
    }
  }
  environment {
    variables = each.value.environment_variable_map
  }
  ephemeral_storage {
    size = each.value.ephemeral_storage_mib
  }
  filename = each.value.source_final_is_local_path ? each.value.source_package_final_archive_local_path : null
  # file_system_config # TODO
  function_name = each.value.name_effective
  handler       = each.value.source_package_handler
  dynamic "image_config" {
    for_each = each.value.source_image_uri == null ? {} : { this = {} }
    content {
      command           = each.value.source_image_command
      entry_point       = each.value.source_image_entry_point
      working_directory = each.value.source_image_working_directory
    }
  }
  image_uri   = each.value.source_image_uri
  kms_key_arn = each.value.kms_key_arn
  layers      = each.value.layer_version_arn_list
  logging_config {
    application_log_level = each.value.log_level_application
    log_format            = each.value.log_format
    log_group             = each.value.log_group_name
    system_log_level      = each.value.log_level_system
  }
  memory_size                        = each.value.memory_size_mib
  package_type                       = each.value.source_package_type
  publish                            = each.value.publish_numbered_version
  publish_to                         = null
  region                             = var.std_map.aws_region_name
  replacement_security_group_ids     = null
  replace_security_groups_on_destroy = false
  reserved_concurrent_executions     = each.value.reserved_concurrent_executions
  role                               = module.function_role[each.key].data.iam_role_arn
  runtime                            = each.value.source_package_runtime
  s3_bucket                          = each.value.source_final_is_s3_object ? each.value.source_package_s3_bucket_name : null
  s3_key                             = each.value.source_final_is_s3_object ? each.value.source_package_s3_object_key : null
  s3_object_version                  = each.value.source_package_s3_object_version
  skip_destroy                       = false
  dynamic "snap_start" {
    for_each = each.value.source_package_snap_start_enabled ? { this = {} } : {}
    content {
      apply_on = "PublishedVersions"
    }
  }
  source_code_hash   = local.create_hash_map[each.key]
  source_kms_key_arn = each.value.source_kms_key_arn
  tags               = each.value.tags
  dynamic "tenancy_config" {
    for_each = each.value.tenant_isolation_mode == null ? {} : { this = {} }
    content {
      tenant_isolation_mode = each.value.tenant_isolation_mode
    }
  }
  timeout = each.value.timeout_seconds
  dynamic "tracing_config" {
    for_each = each.value.tracing_mode == null ? {} : { this = {} }
    content {
      mode = each.value.tracing_mode
    }
  }
  vpc_config {
    ipv6_allowed_for_dual_stack = each.value.vpc_ipv6_allowed
    security_group_ids          = each.value.vpc_security_group_id_list
    subnet_ids                  = each.value.vpc_subnet_id_list
  }

  depends_on = [aws_s3_object.package]
}

module "alarm" {
  source                     = "../../lambda/monitor"
  alert_level_default        = var.alert_level_default
  function_alarm_map_default = var.function_alarm_map_default
  monitor_data               = var.monitor_data
  function_map               = local.lx_map
  std_map                    = var.std_map
}
