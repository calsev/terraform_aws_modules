mock_provider "aws" {
  override_during = plan
  mock_resource "aws_batch_job_definition" {
    defaults = {
      arn = "arn:aws:batch:us-east-1:123456789012:job-definition/native:7"
    }
  }
}

mock_provider "awscc" {
  override_during = plan
  mock_resource "awscc_batch_consumable_resource" {
    defaults = {
      consumable_resource_arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/own"
    }
  }
  mock_resource "awscc_batch_job_definition" {
    defaults = {
      # Reproduce awscc returning the preceding revision after an update.
      job_definition_arn = "arn:aws:batch:us-east-1:123456789012:job-definition/counter:1"
    }
  }
}

override_module {
  target = module.container_role["native"]
  outputs = {
    data = { iam_role_arn = "arn:aws:iam::123456789012:role/native" }
  }
}

override_module {
  target = module.container_role["counter"]
  outputs = {
    data = { iam_role_arn = "arn:aws:iam::123456789012:role/counter" }
  }
}

variables {
  batch_cluster_data = {
    small = {
      instance_allocation_type = "EC2"
      instance_type_memory_gib = 2
      instance_type_num_gpu    = 0
      instance_type_num_vcpu   = 1
    }
  }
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
    iam_role_arn_ecs_task_execution     = "arn:aws:iam::123456789012:role/execution"
    iam_role_arn_rds_monitor            = "unused"
    key_pair_map                        = {}
  }
  job_batch_cluster_key_default = "small"
  job_map = {
    native = {}
    counter = {
      consumable_resource_map = {
        counter = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/counter" }
      }
    }
  }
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
  name_infix_default = false
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = ""
    resource_name_suffix           = ""
    service_resource_access_action = {}
    tags                           = {}
  }
}

# The active revision is unknown until the post-update read completes. Verify that
# read-back against Batch in a live plan; these assertions cover stable submissions
# and compatibility without applying or calling AWS.
run "job_definition_outputs" {
  command = plan

  assert {
    condition     = output.data["native"].job_definition_arn == "arn:aws:batch:us-east-1:123456789012:job-definition/native:7"
    error_message = "Existing aws-provider callers must retain their revisioned ARN."
  }
  assert {
    condition     = output.data["native"].job_definition_arn_latest_rev == output.data["native"].job_definition_arn
    error_message = "The native provider's managed revision must be exposed explicitly."
  }
  assert {
    condition     = output.data["native"].job_definition_arn_latest == "arn:aws:batch:us-east-1:123456789012:job-definition/native"
    error_message = "The native provider's latest ARN must omit the revision."
  }
  assert {
    condition     = output.data["counter"].job_definition_arn == "arn:aws:batch:us-east-1:123456789012:job-definition/counter:1"
    error_message = "The obsolete awscc output remains available for compatibility."
  }
  assert {
    condition     = output.data["counter"].job_definition_arn_latest == "arn:aws:batch:us-east-1:123456789012:job-definition/counter"
    error_message = "The latest ARN must remain usable when awscc reports a stale revision."
  }
  # Cloud Control reads empty lists back as null; sending [] plans a revision on every refresh.
  # Checks what the module sends: the mock provider fills unset attributes itself.
  assert {
    condition = alltrue([
      for field in ["mount_points", "secrets", "ulimits", "volumes"] :
      local.create_job_map_awscc["counter"].container_properties_awscc[field] == null
    ])
    error_message = "Empty awscc container property lists must be null, or every refreshed plan registers a new revision."
  }
}

# counter_total gives a job its own counter, named like the job, holding one unit.
run "own_counter_is_created_and_held" {
  command = plan

  variables {
    job_map = {
      native = {}
      counter = {
        consumable_resource_map = {
          counter = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/counter" }
        }
      }
      own = { counter_total = 3 }
    }
  }

  override_module {
    target = module.container_role["own"]
    outputs = {
      data = { iam_role_arn = "arn:aws:iam::123456789012:role/own" }
    }
  }

  assert {
    condition     = toset(keys(module.counter.data)) == toset(["own"])
    error_message = "Only a job with counter_total may get an own counter."
  }
  assert {
    condition     = module.counter.data["own"].name == "own" && module.counter.data["own"].name == output.data["own"].job_definition_name && module.counter.data["own"].total == 3
    error_message = "The own counter must be named like the job and take its total."
  }
  assert {
    condition     = length(awscc_batch_job_definition.this_job["own"].consumable_resource_properties.consumable_resource_list) == 1 && awscc_batch_job_definition.this_job["own"].consumable_resource_properties.consumable_resource_list[0].consumable_resource == "arn:aws:batch:us-east-1:123456789012:consumable-resource/own" && awscc_batch_job_definition.this_job["own"].consumable_resource_properties.consumable_resource_list[0].quantity == 1
    error_message = "The job must hold one unit of its own counter."
  }
  assert {
    condition     = !contains(keys(local.create_job_map_aws), "own")
    error_message = "A job with an own counter must be defined through awscc."
  }
  assert {
    condition     = output.data["own"].counter.arn == "arn:aws:batch:us-east-1:123456789012:consumable-resource/own" && output.data["native"].counter == null && output.data["counter"].counter == null
    error_message = "The job's data must carry its own counter, and only its own."
  }
  assert {
    condition     = output.data["counter"].consumable_resource_map["counter"].arn == "arn:aws:batch:us-east-1:123456789012:consumable-resource/counter"
    error_message = "A shared counter must stay in the job's data."
  }
}

run "embedded_and_shared_counters_are_both_held" {
  command = plan

  variables {
    job_map = {
      native = {}
      counter = {
        counter_total = 3
        consumable_resource_map = {
          shared = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared", quantity = 2 }
        }
      }
    }
  }

  assert {
    condition     = length(awscc_batch_job_definition.this_job["counter"].consumable_resource_properties.consumable_resource_list) == 2
    error_message = "A job with embedded and shared counters must hold both."
  }
  assert {
    condition = one([
      for v in awscc_batch_job_definition.this_job["counter"].consumable_resource_properties.consumable_resource_list : v.quantity
      if v.consumable_resource == "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared"
      ]) == 2 && one([
      for v in awscc_batch_job_definition.this_job["counter"].consumable_resource_properties.consumable_resource_list : v.quantity
      if v.consumable_resource == "arn:aws:batch:us-east-1:123456789012:consumable-resource/own"
    ]) == 1
    error_message = "The shared counter must retain its ARN and quantity, alongside one unit of the embedded counter."
  }
}

run "own_shared_key_is_allowed_without_an_embedded_counter" {
  command = plan

  variables {
    job_consumable_resource_map_default = {
      own = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared", quantity = 2 }
    }
    job_map = { native = {}, counter = {} }
  }

  assert {
    condition     = length(awscc_batch_job_definition.this_job["counter"].consumable_resource_properties.consumable_resource_list) == 1 && awscc_batch_job_definition.this_job["counter"].consumable_resource_properties.consumable_resource_list[0].consumable_resource == "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared" && awscc_batch_job_definition.this_job["counter"].consumable_resource_properties.consumable_resource_list[0].quantity == 2
    error_message = "The own key remains valid for a shared counter when no embedded counter is enabled."
  }
}

run "own_shared_key_conflicts_with_an_embedded_counter" {
  command = plan

  variables {
    job_map = {
      native = {}
      counter = {
        counter_total = 3
        consumable_resource_map = {
          own = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared", quantity = 2 }
        }
      }
    }
  }

  expect_failures = [awscc_batch_job_definition.this_job]
}

run "own_shared_key_conflicts_with_a_default_embedded_counter" {
  command = plan

  variables {
    job_counter_total_default = 3
    job_map = {
      native = {}
      counter = {
        consumable_resource_map = {
          own = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared", quantity = 2 }
        }
      }
    }
  }

  expect_failures = [awscc_batch_job_definition.this_job]
}

run "default_own_shared_key_conflicts_with_an_embedded_counter" {
  command = plan

  variables {
    job_consumable_resource_map_default = {
      own = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared", quantity = 2 }
    }
    job_map = {
      native  = {}
      counter = { counter_total = 3 }
    }
  }

  expect_failures = [awscc_batch_job_definition.this_job]
}

run "default_own_shared_key_conflicts_with_a_default_embedded_counter" {
  command = plan

  variables {
    job_counter_total_default = 3
    job_consumable_resource_map_default = {
      own = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/shared", quantity = 2 }
    }
    job_map = { native = {}, counter = {} }
  }

  expect_failures = [awscc_batch_job_definition.this_job]
}

# Existing users set no attempts, so their job definitions keep having no retry strategy.
run "retry_strategy_unset_by_default" {
  command = plan

  assert {
    condition     = length(aws_batch_job_definition.this_job["native"].retry_strategy) == 0
    error_message = "A job without retry attempts must have no retry strategy on the aws path."
  }
  # The module sends null; the mock provider fills unset awscc attributes itself.
  assert {
    condition     = local.create_job_map_awscc["counter"].retry_attempts == null
    error_message = "A job without retry attempts must have no retry strategy on the awscc path."
  }
}

run "retry_attempts_are_bounded" {
  command = plan

  variables {
    job_retry_attempts_default = 2
    job_map = {
      native = { retry_attempts = 4 }
      counter = {
        consumable_resource_map = {
          counter = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/counter" }
        }
      }
    }
  }

  assert {
    condition     = aws_batch_job_definition.this_job["native"].retry_strategy[0].attempts == 4
    error_message = "A job's own retry attempts must reach its aws job definition."
  }
  assert {
    condition     = awscc_batch_job_definition.this_job["counter"].retry_strategy.attempts == 2
    error_message = "The default retry attempts must reach the awscc job definition."
  }
}

run "awscc_retry_attempts_override_the_default" {
  command = plan

  variables {
    job_retry_attempts_default = 2
    job_map = {
      native = {}
      counter = {
        retry_attempts = 5
        consumable_resource_map = {
          counter = { arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/counter" }
        }
      }
    }
  }

  assert {
    condition     = awscc_batch_job_definition.this_job["counter"].retry_strategy.attempts == 5
    error_message = "A job's own retry attempts must override the module default in its awscc job definition."
  }
}

run "retry_attempts_above_ten_are_rejected" {
  command = plan

  variables {
    job_retry_attempts_default = 11
  }

  expect_failures = [var.job_retry_attempts_default]
}

run "job_retry_attempts_above_ten_are_rejected" {
  command = plan

  variables {
    job_map = {
      native = { retry_attempts = 11 }
    }
  }

  expect_failures = [var.job_map]
}

run "job_retry_attempts_below_one_are_rejected" {
  command = plan

  variables {
    job_map = {
      native = { retry_attempts = 0 }
    }
  }

  expect_failures = [var.job_map]
}

run "retry_attempts_below_one_are_rejected" {
  command = plan

  variables {
    job_retry_attempts_default = 0
  }

  expect_failures = [var.job_retry_attempts_default]
}

run "failures_are_handled_by_monitor" {
  command = plan

  assert {
    condition     = alltrue([for job in values(output.data) : !contains(keys(job), "alert")])
    error_message = "Batch jobs must leave failure alerts to the shared monitoring stack."
  }
}

# The rollout guard: outside com, the jobs plan only once the monitoring stack's state holds
# every shared failure rule with its target, so their old rules are never removed first.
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
        codedeploy = { event_rule_arn = "codedeploy-rule", event_target_arn = null }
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

  expect_failures = [output.data]
}

run "guard_passes_stg_with_shared_rules" {
  command = plan

  variables {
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

  assert {
    condition     = length(output.data) == 2
    error_message = "With every shared rule and target in place, a stg plan must go ahead."
  }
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

  assert {
    condition     = length(output.data) == 2
    error_message = "com creates the shared rules, so its plan must not wait for them."
  }
}
