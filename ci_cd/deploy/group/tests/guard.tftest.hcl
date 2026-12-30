mock_provider "aws" {
  override_during = plan
}

# The rollout guard: outside com, a plan goes ahead only once the monitoring stack's state
# holds every shared failure rule with its target, so the old deployment group failure rules,
# which these replaced, are never removed first. The guard is a precondition of the
# module's output, so no deployment group is needed to reach it.
variables {
  ci_cd_account_data = {
    bucket    = { name_effective = "unused", policy = { policy_map = {} } }
    code_star = { connection = {} }
    log       = { log_group_name = "unused", policy_map = {} }
    policy    = { vpc_net = { iam_policy_arn = "unused" } }
    role = {
      build  = { basic = { iam_role_arn = "unused" } }
      deploy = { ecs = { iam_role_arn = "unused" } }
    }
  }
  deployment_app_data_map    = {}
  deployment_config_data_map = {}
  deployment_map             = {}
  ecs_cluster_data_map       = {}
  ecs_service_data_map       = {}
  elb_target_data_map        = {}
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
