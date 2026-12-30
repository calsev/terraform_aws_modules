mock_provider "aws" {
  override_during = plan

  mock_data "aws_ec2_instance_type" {
    defaults = {
      default_vcpus                  = 2
      supported_architectures        = ["arm64"]
      supported_root_device_types    = ["ebs"]
      supported_virtualization_types = ["hvm"]
    }
  }

  mock_data "aws_ami" {
    defaults = {
      id               = "ami-0123456789abcdef0"
      architecture     = "arm64"
      root_device_name = "/dev/xvda"
    }
  }

  mock_resource "aws_autoscaling_group" {
    defaults = { arn = "arn:aws:autoscaling:test-region-1:123456789012:autoScalingGroup:1234:autoScalingGroupName/test" }
  }

  mock_resource "aws_batch_compute_environment" {
    defaults = { arn = "arn:aws:batch:test-region-1:123456789012:compute-environment/test" }
  }
}

mock_provider "local" {
  override_during = plan
}

override_module {
  target = module.log_group
  outputs = {
    data = {
      host_exec  = { log_group_name = "/test/host-exec" }
      staff_exec = { log_group_name = "/test/staff-exec" }
    }
  }
}

variables {
  compute_map = {
    host = { instance_type = "t4g.small" }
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
    alert = {
      topic_map = {
        general_medium = {
          policy_map = {}
          topic_arn  = "arn:aws:sns:test-region-1:123456789012:general-medium"
        }
      }
    }
    ecs_ssm_param_map = {
      cpu = { policy_map = {}, name_effective = "/test/cwagent/cpu" }
      gpu = { policy_map = {}, name_effective = "/test/cwagent/gpu" }
    }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "test-region-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-test"
    service_resource_access_action = {}
    tags                           = {}
  }
  vpc_data_map = {
    main = {
      name_simple           = "main"
      security_group_id_map = { world_all_out = "sg-0123456789abcdef0" }
      segment_map = {
        internal = {
          route_public  = false
          subnet_id_map = { a = "subnet-0123456789abcdef0", b = "subnet-1123456789abcdef0" }
          subnet_map = {
            a = { availability_zone_name = "test-region-1a" }
            b = { availability_zone_name = "test-region-1b" }
          }
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.0.0/16"
      vpc_id               = "vpc-0123456789abcdef0"
      vpc_ipv6_cidr_block  = ""
    }
  }
  vpc_key_default = "main"
}

run "dev_ecs_keeps_container_insights_off_and_skips_the_agent" {
  command = plan

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["host"].setting).value == "disabled"
    error_message = "Container Insights must remain off in dev."
  }
  assert {
    condition     = !strcontains(module.compute_common.user_data_map["host"], "amazon-cloudwatch-agent-ctl -a fetch-config")
    error_message = "Dev ECS service hosts must boot without starting the CloudWatch agent."
  }
}

run "stg_ecs_keeps_container_insights_off_and_skips_the_agent" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "stg" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["host"].setting).value == "disabled"
    error_message = "Container Insights must remain off in stg."
  }
  assert {
    condition     = !strcontains(module.compute_common.user_data_map["host"], "amazon-cloudwatch-agent-ctl -a fetch-config")
    error_message = "Stg ECS service hosts must boot without starting the CloudWatch agent."
  }
}

run "prd_ecs_starts_the_agent_and_honors_the_cluster_opt_out" {
  command = plan

  variables {
    compute_map = {
      host  = { instance_type = "t4g.small" }
      staff = { instance_type = "t4g.small" }
    }
    container_insights_disabled_cluster_keys = ["staff"]
    std_map                                  = merge(var.std_map, { env = "prd" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["staff"].setting).value == "disabled"
    error_message = "The selected production cluster must disable Container Insights."
  }
  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["host"].setting).value == "enabled"
    error_message = "The other production cluster must keep Container Insights enabled."
  }
  assert {
    condition = alltrue([
      for user_data in module.compute_common.user_data_map :
      strcontains(user_data, "amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c ssm:/test/cwagent/cpu -s")
    ])
    error_message = "Production ECS hosts must still start the CloudWatch agent with its CPU configuration."
  }
  assert {
    condition = alltrue([
      for template in module.compute_common.data : !contains(keys(template), "cloudwatch_agent_metrics_enabled")
    ])
    error_message = "The per-template agent setting must stay out of the launch template output, which ECS and OpenVPN stacks re-export."
  }
}

run "com_ecs_keeps_container_insights_off_and_starts_the_agent" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "com" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["host"].setting).value == "disabled"
    error_message = "Container Insights must remain off in com."
  }
  assert {
    condition     = strcontains(module.compute_common.user_data_map["host"], "amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c ssm:/test/cwagent/cpu -s")
    error_message = "Com ECS hosts must still start the CloudWatch agent with its CPU configuration."
  }
}

run "dev_batch_starts_the_agent_by_default" {
  command = plan

  module {
    source = "../../batch/compute"
  }

  assert {
    condition     = strcontains(module.compute_common.user_data_map["host"], "amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c ssm:/test/cwagent/cpu -s")
    error_message = "Without an override, dev Batch hosts must start the CloudWatch agent with its CPU configuration."
  }
}

run "batch_agent_override_is_per_template" {
  command = plan

  module {
    source = "../../batch/compute"
  }

  variables {
    compute_map = {
      blue  = { instance_type = "t4g.small" }
      green = { instance_type = "t4g.small", cloudwatch_agent_metrics_enabled = false }
    }
  }

  assert {
    condition     = strcontains(module.compute_common.user_data_map["blue"], "amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c ssm:/test/cwagent/cpu -s")
    error_message = "The other Batch template must still start the agent."
  }
  assert {
    condition     = !strcontains(module.compute_common.user_data_map["green"], "amazon-cloudwatch-agent-ctl -a fetch-config")
    error_message = "An explicit opt-out must omit the agent start from Batch user data."
  }
}

run "development_ecs_skips_the_agent" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "development" })
  }

  assert {
    condition     = !strcontains(module.compute_common.user_data_map["host"], "amazon-cloudwatch-agent-ctl -a fetch-config")
    error_message = "Development ECS hosts must boot without starting the CloudWatch agent."
  }
}

run "staging_ecs_skips_the_agent" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "staging" })
  }

  assert {
    condition     = !strcontains(module.compute_common.user_data_map["host"], "amazon-cloudwatch-agent-ctl -a fetch-config")
    error_message = "Staging ECS hosts must boot without starting the CloudWatch agent."
  }
}

run "prod_ecs_enables_container_insights" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "prod" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["host"].setting).value == "enabled"
    error_message = "The prod spelling must enable Container Insights."
  }
}
