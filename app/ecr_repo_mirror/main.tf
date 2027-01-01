module "ecr_repo" {
  source = "../../ecr/repo"
  repo_map = {
    (var.ecr_repo_name) = {}
  }
  repo_lifecycle_tag_map_default = var.repo_lifecycle_tag_map_default
  std_map                        = var.std_map
}

module "computation" {
  source = "../../ecs/compute"
  compute_map = {
    (var.task_name) = {
      execute_command_log_encryption_enabled = var.execute_command_log_encryption_enabled
      instance_type                          = var.instance_type
      min_instances                          = var.min_instances
    }
  }
  monitor_data                        = var.monitor_data
  iam_data                            = var.iam_data
  std_map                             = var.std_map
  vpc_az_key_list_default             = var.vpc_az_key_list_default
  vpc_data_map                        = var.vpc_data_map
  vpc_key_default                     = var.vpc_key_default
  vpc_security_group_key_list_default = var.vpc_security_group_key_list_default
  vpc_segment_key_default             = var.vpc_segment_key_default
}

module "ecr_mirror_task" {
  source           = "../../ecs/task"
  ecs_cluster_data = module.computation.data
  iam_data         = var.iam_data
  monitor_data     = var.monitor_data
  std_map          = var.std_map
  task_map = {
    (var.task_name) = {
      container_definition_map = local.mirror_container_definition_map
      schedule_expression      = var.schedule_expression
      ecs_cluster_arn          = module.computation.data[var.task_name].ecs_cluster_arn
      role_policy_attach_arn_map = {
        get_token        = var.iam_data.iam_policy_arn_ecr_get_token
        image_read_write = module.ecr_mirror_policy.data["ecr_mirror"].policy_map["read_write"].iam_policy_arn
      }
    }
  }
}

module "task_trigger" {
  source = "../../event/trigger/base"
  event_map = {
    (var.task_name) = {
      definition_arn = module.ecr_mirror_task.data[var.task_name].task_definition_arn_latest
      # The shared start-task policy passes only the execution role; RunTask also passes the task role
      role_policy_inline_json_map = {
        pass_task_role = data.aws_iam_policy_document.trigger_pass_task_role.json
      }
      target_arn = module.computation.data[var.task_name].ecs_cluster_arn
    }
  }
  event_schedule_expression_default   = var.schedule_expression
  event_target_service_default        = "ecs"
  iam_data                            = var.iam_data
  monitor_data                        = var.monitor_data
  std_map                             = var.std_map
  vpc_az_key_list_default             = var.vpc_az_key_list_default
  vpc_data_map                        = var.vpc_data_map
  vpc_key_default                     = var.vpc_key_default
  vpc_security_group_key_list_default = var.vpc_security_group_key_list_default
  vpc_segment_key_default             = var.vpc_segment_key_default
}
