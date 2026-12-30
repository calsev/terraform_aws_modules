mock_provider "aws" {
  override_during = plan
}

# The rollout guard: outside the common environment a plan goes ahead only once the monitoring stack's state
# holds every shared failure rule with its target, so the old ECS task failure rules,
# which these replaced, are never removed first. The guard is a precondition of the
# module's output, so no ECS task is needed to reach it.
variables {
  ecs_cluster_data = {}
  iam_data = {
    iam_instance_profile_arn_ecs        = "unused"
    iam_policy_arn_batch_submit_job     = "unused"
    iam_policy_arn_ec2_associate_eip    = "unused"
    iam_policy_arn_ec2_modify_attribute = "unused"
    iam_policy_arn_ecr_get_token        = "unused"
    iam_policy_arn_ecs_exec_ssm         = "unused"
    iam_policy_arn_ecs_start_task       = "unused"
    iam_policy_arn_ecs_task_execution   = "unused"
    iam_policy_arn_lambda_vpc           = "unused"
    iam_role_arn_backup_create          = "unused"
    iam_role_arn_batch_service          = "unused"
    iam_role_arn_batch_spot_fleet       = "unused"
    iam_role_arn_ecs_task_execution     = "unused"
    iam_role_arn_rds_monitor            = "unused"
    key_pair_map                        = {}
  }
  task_map = {}
  monitor_data = {
    alert = { topic_map = {} }
    ecs_ssm_param_map = {
      cpu = { policy_map = {}, name_effective = "unused" }
      gpu = { policy_map = {}, name_effective = "unused" }
    }
    failure_alert = {
      batch_job  = { event_rule_arn = "batch-rule", event_target_arn = "batch-target" }
      codedeploy = { event_rule_arn = "codedeploy-rule", event_target_arn = "codedeploy-target" }
      ecs_task   = { event_rule_arn = "ecs-rule", event_target_arn = "ecs-target" }
    }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = null
    config_name                    = "test"
    env                            = "stg"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = ""
    resource_name_suffix           = ""
    service_resource_access_action = {}
    tags                           = {}
  }
}

run "guard_blocks_stg_without_shared_rules" {
  command = plan

  variables {
    monitor_data = {
      alert = { topic_map = {} }
      ecs_ssm_param_map = {
        cpu = { policy_map = {}, name_effective = "unused" }
        gpu = { policy_map = {}, name_effective = "unused" }
      }
    }
  }

  expect_failures = [output.data]
}

run "guard_blocks_stg_with_a_missing_target" {
  command = plan

  variables {
    monitor_data = {
      alert = { topic_map = {} }
      ecs_ssm_param_map = {
        cpu = { policy_map = {}, name_effective = "unused" }
        gpu = { policy_map = {}, name_effective = "unused" }
      }
      failure_alert = {
        batch_job  = { event_rule_arn = "batch-rule", event_target_arn = "batch-target" }
        codedeploy = { event_rule_arn = "codedeploy-rule", event_target_arn = "codedeploy-target" }
        ecs_task   = { event_rule_arn = "ecs-rule", event_target_arn = null }
      }
    }
  }

  expect_failures = [output.data]
}

run "guard_passes_stg_with_shared_rules" {
  command = plan
}

run "guard_skips_com" {
  command = plan

  variables {
    monitor_data = {
      alert = { topic_map = {} }
      ecs_ssm_param_map = {
        cpu = { policy_map = {}, name_effective = "unused" }
        gpu = { policy_map = {}, name_effective = "unused" }
      }
    }
    std_map = {
      access_title_map               = {}
      aws_account_id                 = "123456789012"
      aws_region_name                = null
      config_name                    = "test"
      env                            = "com"
      iam_partition                  = "aws"
      name_replace_regex             = "/[^a-zA-Z0-9-]/"
      resource_name_prefix           = ""
      resource_name_suffix           = ""
      service_resource_access_action = {}
      tags                           = {}
    }
  }
}

run "guard_skips_common" {
  command = plan

  variables {
    monitor_data = {
      alert = { topic_map = {} }
      ecs_ssm_param_map = {
        cpu = { policy_map = {}, name_effective = "unused" }
        gpu = { policy_map = {}, name_effective = "unused" }
      }
    }
    std_map = merge(var.std_map, { env = "common" })
  }
}
