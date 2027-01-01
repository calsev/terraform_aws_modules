module "service_deploy_policy" {
  source     = "../../iam/policy/identity/ecs/service"
  policy_map = local.create_ci_cd_deploy_policy_map
  std_map    = var.std_map
}

module "code_build_role" {
  source             = "../../iam/role/code_build"
  for_each           = local.lx_map
  ci_cd_account_data = var.ci_cd_account_data
  name               = "${each.key}_deploy"
  role_policy_attach_arn_map_default = each.value.deployment_uses_codedeploy ? {} : {
    deploy_service = module.service_deploy_policy.data[each.key].policy_map["read_write"].iam_policy_arn
  }
  # Runs and watches the one-off tasks of both the PreDeploy and PostDeploy stages
  role_policy_inline_json_map_default = merge(length(each.value.pre_deploy_task_map) + length(each.value.post_deploy_task_map) == 0 ? {} : {
    post_deploy_task = jsonencode({
      Version = "2012-10-17"
      Statement = concat([
        {
          Action    = ["ecs:RunTask"]
          Condition = { ArnEquals = { "ecs:cluster" = local.ecs_cluster_data[each.key].ecs_cluster_arn } }
          Effect    = "Allow"
          Resource  = ["${module.ecs_task.data[each.key].task_definition_arn_latest}:*"]
        },
        {
          Action   = ["ecs:DescribeTasks", "ecs:StopTask"]
          Effect   = "Allow"
          Resource = ["arn:${var.std_map.iam_partition}:ecs:${var.std_map.aws_region_name}:${var.std_map.aws_account_id}:task/${local.ecs_cluster_data[each.key].name_effective}/*"]
        },
        {
          Action    = ["iam:PassRole"]
          Condition = { StringEquals = { "iam:PassedToService" = "ecs-tasks.amazonaws.com" } }
          Effect    = "Allow"
          Resource  = [module.ecs_task.data[each.key].role.iam_role_arn, module.ecs_task.data[each.key].iam_role_arn_execution]
        },
        {
          Action   = ["logs:FilterLogEvents"]
          Effect   = "Allow"
          Resource = [module.ecs_task.data[each.key].log.log_group_arn, "${module.ecs_task.data[each.key].log.log_group_arn}:*"]
        },
        ], [
        # A wait_for_old_tasks task's wait (wait_for_old_tasks.py): the service, its tasks, and
        # the pinned digest's image configs with the build labels
        for statement in [
          {
            Action   = ["ecs:DescribeServices"]
            Effect   = "Allow"
            Resource = ["arn:${var.std_map.iam_partition}:ecs:${var.std_map.aws_region_name}:${var.std_map.aws_account_id}:service/${local.ecs_cluster_data[each.key].name_effective}/${module.ecs_service.data[each.key].name_effective}"]
          },
          {
            Action    = ["ecs:ListTasks"]
            Condition = { ArnEquals = { "ecs:cluster" = local.ecs_cluster_data[each.key].ecs_cluster_arn } }
            Effect    = "Allow"
            Resource  = ["*"]
          },
          {
            Action   = ["ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"]
            Effect   = "Allow"
            Resource = [each.value.image_repository_arn]
          },
        ] : statement if each.value.wait_for_old_tasks_enabled
      ])
    })
    }, each.value.deployment_uses_codedeploy && each.value.image_has_default ? {
    pinned_deploy = jsonencode({
      Version = "2012-10-17"
      Statement = concat([
        {
          Action   = ["ecs:RegisterTaskDefinition", "ecs:TagResource"]
          Effect   = "Allow"
          Resource = ["${module.ecs_task.data[each.key].task_definition_arn_latest}:*"]
        },
        {
          Action    = ["iam:PassRole"]
          Condition = { StringEquals = { "iam:PassedToService" = "ecs-tasks.amazonaws.com" } }
          Effect    = "Allow"
          Resource  = [module.ecs_task.data[each.key].role.iam_role_arn, module.ecs_task.data[each.key].iam_role_arn_execution]
        },
        {
          # Sets the configured count, as the service has no tasks until its image exists
          Action   = ["ecs:UpdateService"]
          Effect   = "Allow"
          Resource = ["arn:${var.std_map.iam_partition}:ecs:${var.std_map.aws_region_name}:${var.std_map.aws_account_id}:service/${local.ecs_cluster_data[each.key].name_effective}/${module.ecs_service.data[each.key].name_effective}"]
        },
        {
          Action   = ["ecr:BatchGetImage", "ecr:DescribeImages", "ecr:GetLifecyclePolicy", "ecr:ListImages", "ecr:PutImage"]
          Effect   = "Allow"
          Resource = [each.value.image_repository_arn]
        },
        ], each.value.deploy_producer == null ? [] : [
        {
          Action   = ["codepipeline:ListActionExecutions", "codepipeline:GetPipelineExecution"]
          Effect   = "Allow"
          Resource = [each.value.deploy_producer.pipeline_arn]
        }
      ])
    })
  } : {})
  role_policy_managed_name_map_default = each.value.deployment_uses_codedeploy ? {
    deploy_start = "AWSCodeDeployDeployerAccess"
  } : {}
  role_path_default = var.role_path_default
  std_map           = var.std_map
  vpc_access        = var.build_vpc_access_default
}
