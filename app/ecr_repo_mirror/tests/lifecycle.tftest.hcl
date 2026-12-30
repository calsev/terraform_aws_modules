mock_provider "aws" {
  override_during = plan

  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
}

override_module {
  target  = module.ecr_repo.module.repo_policy
  outputs = { data = { ecr_repo_mirror = {} } }
}

override_module {
  target  = module.computation
  outputs = { data = { ecr_mirror = { ecs_cluster_arn = "arn:aws:ecs:test-region-1:123456789012:cluster/test" } } }
}

override_module {
  target = module.ecr_mirror_policy
  outputs = {
    data = {
      ecr_mirror = { policy_map = { read_write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/test" } } }
    }
  }
}

override_module {
  target = module.ecr_mirror_task
  outputs = {
    data = {
      ecr_mirror = {
        role                       = { iam_role_arn = "arn:aws:iam::123456789012:role/test" }
        task_definition_arn_latest = "arn:aws:ecs:test-region-1:123456789012:task-definition/test"
      }
    }
  }
}

override_module {
  target  = module.task_trigger
  outputs = { data = {} }
}

variables {
  iam_data = {
    iam_instance_profile_arn_ecs        = "test"
    iam_policy_arn_batch_submit_job     = "test"
    iam_policy_arn_ec2_associate_eip    = "test"
    iam_policy_arn_ec2_modify_attribute = "test"
    iam_policy_arn_ecr_get_token        = "test"
    iam_policy_arn_ecs_exec_ssm         = "test"
    iam_policy_arn_ecs_start_task       = "test"
    iam_policy_arn_ecs_task_execution   = "test"
    iam_policy_arn_lambda_vpc           = "test"
    iam_role_arn_backup_create          = "test"
    iam_role_arn_batch_service          = "test"
    iam_role_arn_batch_spot_fleet       = "test"
    iam_role_arn_ecs_task_execution     = "test"
    iam_role_arn_rds_monitor            = "test"
    key_pair_map                        = {}
  }
  monitor_data = {
    alert = { topic_map = {} }
    ecs_ssm_param_map = {
      cpu = { policy_map = {}, name_effective = "test-cpu" }
      gpu = { policy_map = {}, name_effective = "test-gpu" }
    }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "test-region-1"
    config_name                    = "test"
    env                            = "com"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "test-"
    resource_name_suffix           = ""
    service_resource_access_action = {}
    tags                           = {}
  }
  vpc_data_map = {}
}

run "mirror_without_a_supplied_map_keeps_the_generic_lifecycle" {
  command = plan

  assert {
    condition = jsonencode({
      for rule in output.data.repo["ecr_repo_mirror"].lifecycle_rule_list :
      rule.rulePriority => try(rule.selection.tagPatternList, null)
      }) == jsonencode({
      1 = null
      5 = ["v_*"]
      6 = ["*"]
    })
    error_message = "A mirror without a supplied tag map must keep the generic lifecycle rules."
  }
}

run "mirror_forwards_a_supplied_map_to_its_repository" {
  command = plan

  variables {
    repo_lifecycle_tag_map_default = {
      2 = { tag_max_count = 4, tag_pattern_list = ["release*"] }
      6 = { tag_pattern_list = ["*"] }
    }
  }

  assert {
    condition = jsonencode({
      for rule in output.data.repo["ecr_repo_mirror"].lifecycle_rule_list :
      rule.rulePriority => { count = rule.selection.countNumber, tags = try(rule.selection.tagPatternList, null) }
      }) == jsonencode({
      1 = { count = 7, tags = null }
      2 = { count = 4, tags = ["release*"] }
      6 = { count = 9, tags = ["*"] }
    })
    error_message = "A mirror must forward its supplied tag map to the repository's lifecycle."
  }
}
