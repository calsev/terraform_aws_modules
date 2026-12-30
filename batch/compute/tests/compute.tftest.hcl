mock_provider "aws" {
  override_during = plan
  mock_resource "aws_batch_compute_environment" {
    defaults = {
      arn = "arn:aws:batch:us-east-1:123456789012:compute-environment/test"
    }
  }
  mock_resource "aws_batch_job_queue" {
    defaults = {
      arn = "arn:aws:batch:us-east-1:123456789012:job-queue/test"
    }
  }
}

# The launch template module looks up AMIs; its own behavior is not under test here.
override_module {
  target = module.compute_common
  outputs = {
    data = {
      gb_2 = {
        has_gpu                 = false
        image_id                = "ami-0000000000000000a"
        instance_type           = "c6g.medium"
        instance_type_num_vcpu  = 1
        launch_template_id      = "lt-0000000000000000a"
        launch_template_version = 1
      }
    }
  }
}

variables {
  compute_map = {
    gb_2 = {
      instance_type = "c6g.medium"
    }
  }
  iam_data = {
    iam_instance_profile_arn_ecs        = "arn:aws:iam::123456789012:instance-profile/ecs"
    iam_policy_arn_batch_submit_job     = "unused"
    iam_policy_arn_ec2_associate_eip    = "unused"
    iam_policy_arn_ec2_modify_attribute = "unused"
    iam_policy_arn_ecr_get_token        = "unused"
    iam_policy_arn_ecs_exec_ssm         = "unused"
    iam_policy_arn_ecs_start_task       = "unused"
    iam_policy_arn_ecs_task_execution   = "unused"
    iam_policy_arn_lambda_vpc           = "unused"
    iam_role_arn_backup_create          = "unused"
    iam_role_arn_batch_service          = "arn:aws:iam::123456789012:role/batch"
    iam_role_arn_batch_spot_fleet       = "unused"
    iam_role_arn_ecs_task_execution     = "unused"
    iam_role_arn_rds_monitor            = "unused"
    key_pair_map                        = {}
  }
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
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
  vpc_data_map = {
    main = {
      name_simple           = "main"
      security_group_id_map = { world_all_out = "sg-0000000000000000a" }
      segment_map = {
        internal = {
          route_public  = false
          subnet_id_map = { a = "subnet-a", b = "subnet-b" }
          subnet_map = {
            a = { availability_zone_name = "us-east-1a" }
            b = { availability_zone_name = "us-east-1b" }
          }
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.0.0/16"
      vpc_id               = "vpc-0000000000000000a"
      vpc_ipv6_cidr_block  = ""
    }
  }
  vpc_key_default = "main"
}

run "existing_callers_keep_best_fit_and_a_queue" {
  command = plan

  assert {
    condition     = aws_batch_compute_environment.this_compute_env["gb_2"].compute_resources[0].allocation_strategy == "BEST_FIT"
    error_message = "Callers that set no strategy must keep BEST_FIT."
  }
  assert {
    condition     = length(aws_batch_compute_environment.this_compute_env["gb_2"].update_policy) == 0
    error_message = "BEST_FIT CEs get no update policy."
  }
  assert {
    condition     = output.data["gb_2"].batch_job_queue_arn == "arn:aws:batch:us-east-1:123456789012:job-queue/test"
    error_message = "Callers that set nothing must keep their queue."
  }
  assert {
    condition     = aws_batch_job_queue.this_job_queue["gb_2"].name == "app-test-gb-2-dev-usea1"
    error_message = "The queue name must not change."
  }
}

run "allocation_strategy_reaches_the_ce" {
  command = plan

  variables {
    compute_map = {
      gb_2 = {
        instance_allocation_strategy = "BEST_FIT_PROGRESSIVE"
        instance_type                = "c6g.medium"
      }
    }
  }

  assert {
    condition     = aws_batch_compute_environment.this_compute_env["gb_2"].compute_resources[0].allocation_strategy == "BEST_FIT_PROGRESSIVE"
    error_message = "The configured strategy must reach the CE."
  }
  assert {
    condition     = length(aws_batch_compute_environment.this_compute_env["gb_2"].update_policy) == 1
    error_message = "An updatable strategy gets the update policy."
  }
}

run "queue_opt_out_makes_no_queue" {
  command = plan

  variables {
    compute_job_queue_enabled_default = false
  }

  assert {
    condition     = length(aws_batch_job_queue.this_job_queue) == 0
    error_message = "With queues disabled, no queue may be created."
  }
  assert {
    condition     = output.data["gb_2"].batch_job_queue_arn == null
    error_message = "With queues disabled, the queue ARN is null."
  }
  assert {
    condition     = output.data["gb_2"].batch_compute_environment_arn == "arn:aws:batch:us-east-1:123456789012:compute-environment/test"
    error_message = "The CE is still created."
  }
}

# The launch template module (overridden above) gets create_template_map as its
# compute_map, so the setting must survive this module's compute_map type.
run "agent_override_reaches_the_launch_template_module" {
  command = plan

  variables {
    compute_map = {
      gb_2 = {
        cloudwatch_agent_metrics_enabled = false
        instance_type                    = "c6g.medium"
      }
    }
  }

  assert {
    condition     = local.create_template_map["gb_2"].cloudwatch_agent_metrics_enabled == false
    error_message = "The launch template must receive the explicit agent opt-out."
  }
}

run "unset_agent_inherits_the_template_default" {
  command = plan

  assert {
    condition     = local.create_template_map["gb_2"].cloudwatch_agent_metrics_enabled == null
    error_message = "An omitted agent setting must leave the launch template default in effect."
  }
}

run "detailed_monitoring_reaches_the_launch_template_module" {
  command = plan

  variables {
    compute_map = {
      gb_2 = {
        instance_type               = "c6g.medium"
        monitoring_advanced_enabled = false
      }
    }
  }

  assert {
    condition     = local.create_template_map["gb_2"].monitoring_advanced_enabled == false
    error_message = "The detailed monitoring setting must reach the launch template module."
  }
}

run "unset_detailed_monitoring_keeps_the_template_default" {
  command = plan

  assert {
    condition     = local.create_template_map["gb_2"].monitoring_advanced_enabled == null
    error_message = "Without a setting, the launch template module must apply its default."
  }
}
