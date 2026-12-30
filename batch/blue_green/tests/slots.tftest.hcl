# Blue/green slots for a stack's shared CEs: the CEs and queues the module
# makes, and the queue map consumers read.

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
  target = module.compute.module.compute_common
  outputs = {
    data = {
      mem_4_blue = {
        has_gpu                  = false
        image_id                 = "ami-0000000000000000a"
        instance_type            = "m6g.medium"
        instance_type_memory_gib = 4
        instance_type_num_gpu    = 0
        instance_type_num_vcpu   = 1
        launch_template_id       = "lt-0000000000000000a"
        launch_template_version  = 1
      }
      mem_4_green = {
        has_gpu                  = false
        image_id                 = "ami-0000000000000000a"
        instance_type            = "m6g.medium"
        instance_type_memory_gib = 4
        instance_type_num_gpu    = 0
        instance_type_num_vcpu   = 1
        launch_template_id       = "lt-0000000000000000a"
        launch_template_version  = 1
      }
      mem_8_blue = {
        has_gpu                  = false
        image_id                 = "ami-0000000000000000a"
        instance_type            = "r6g.medium"
        instance_type_memory_gib = 8
        instance_type_num_gpu    = 0
        instance_type_num_vcpu   = 1
        launch_template_id       = "lt-0000000000000000a"
        launch_template_version  = 1
      }
      mem_8_green = {
        has_gpu                  = false
        image_id                 = "ami-0000000000000000a"
        instance_type            = "r6g.medium"
        instance_type_memory_gib = 8
        instance_type_num_gpu    = 0
        instance_type_num_vcpu   = 1
        launch_template_id       = "lt-0000000000000000a"
        launch_template_version  = 1
      }
    }
  }
}

variables {
  compute_max_instances_default = 64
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
    iam_role_arn_batch_spot_fleet       = "arn:aws:iam::123456789012:role/spot"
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
  vpc_key_default        = "main"
  image_id_blue_default  = "ami-0000000000000000a"
  image_id_green_default = "ami-0000000000000000b"
  queue_map = {
    mem_4 = {
      instance_type = "m6g.medium"
    }
    mem_8 = {
      instance_type = "r6g.medium"
    }
  }
  slot_active_default = "blue"
  slot_enabled_list   = ["blue", "green"]
}

run "blue_only_bootstrap_makes_only_blue_ces" {
  command = plan

  variables {
    slot_enabled_list = ["blue"]
  }

  assert {
    condition     = toset(keys(module.compute.data)) == toset(["mem_4_blue", "mem_8_blue"])
    error_message = "With only blue enabled, only blue CEs may exist."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].compute_key_active == "mem_4_blue" && output.data.queue_map["mem_8"].compute_key_active == "mem_8_blue"
    error_message = "Queues must target the blue CEs."
  }
}

run "both_slots_make_a_pair_per_queue" {
  command = plan

  assert {
    condition     = toset(keys(module.compute.data)) == toset(["mem_4_blue", "mem_4_green", "mem_8_blue", "mem_8_green"])
    error_message = "Each queue must have a blue and a green CE."
  }
  assert {
    condition     = toset(keys(module.queue.data)) == toset(["mem_4", "mem_8"])
    error_message = "Each queue key must have one stable queue."
  }
  assert {
    condition     = local.compute_map["mem_4_green"].image_id == "ami-0000000000000000b" && local.compute_map["mem_4_blue"].image_id == "ami-0000000000000000a"
    error_message = "Each slot must use its own pinned AMI."
  }
  assert {
    condition     = local.compute_map["mem_8_blue"].instance_type == "r6g.medium" && local.compute_map["mem_8_green"].instance_type == "r6g.medium"
    error_message = "Both slots must use the queue's instance type."
  }
  assert {
    condition     = module.compute.data["mem_8_blue"].max_instances == 64 && module.compute.data["mem_8_blue"].min_instances == 0
    error_message = "Slots must take the default instance limits."
  }
  assert {
    condition     = alltrue([for k, v in module.compute.data : v.batch_job_queue_arn == null])
    error_message = "The CEs must get no queues of their own."
  }
}

# What consumers read: per queue, the active CE's sizing and the stable queue's ARN.
run "queue_map_carries_sizing_and_the_queue" {
  command = plan

  assert {
    condition     = output.data.queue_map["mem_8"].instance_type_memory_gib == 8 && output.data.queue_map["mem_8"].instance_type_num_vcpu == 1 && output.data.queue_map["mem_8"].instance_allocation_type == "EC2"
    error_message = "The queue map must carry the active CE's sizing."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].batch_job_queue_arn == "arn:aws:batch:us-east-1:123456789012:job-queue/test"
    error_message = "The queue map must carry the stable queue's ARN."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].name_effective == module.queue.data["mem_4"].name_effective
    error_message = "The queue's data must win over the CE's."
  }
}

# Step 1 of an update: a new AMI on the inactive slot changes only those CEs.
run "inactive_ami_change_leaves_active_slot_unchanged" {
  command = plan

  variables {
    image_id_green_default = "ami-0000000000000000c"
  }

  assert {
    condition     = local.compute_map["mem_4_green"].image_id == "ami-0000000000000000c" && local.compute_map["mem_8_green"].image_id == "ami-0000000000000000c"
    error_message = "The inactive slots must take the new AMI."
  }
  assert {
    condition     = local.compute_map["mem_4_blue"].image_id == "ami-0000000000000000a" && local.compute_map["mem_4_blue"].instance_type == "m6g.medium"
    error_message = "The active CE's settings must not change."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].compute_key_active == "mem_4_blue"
    error_message = "The queue must keep targeting the active CE."
  }
}

run "agent_defaults_to_the_template_default" {
  command = plan

  assert {
    condition     = alltrue([for v in values(local.compute_map) : v.cloudwatch_agent_metrics_enabled == null])
    error_message = "Both slots must inherit the agent setting when no slot overrides it."
  }
}

run "agent_override_applies_only_to_green_across_queues" {
  command = plan

  variables {
    cloudwatch_agent_metrics_enabled_by_slot = { green = false }
  }

  assert {
    condition     = alltrue([for k, v in local.compute_map : endswith(k, "_green") ? v.cloudwatch_agent_metrics_enabled == false : v.cloudwatch_agent_metrics_enabled == null])
    error_message = "Only the two green CEs should override agent startup."
  }
  assert {
    condition     = alltrue([for v in values(local.compute_map) : v.monitoring_advanced_enabled == null])
    error_message = "Changing agent startup must preserve detailed monitoring in both slots."
  }
}

run "detailed_monitoring_defaults_to_the_template_default" {
  command = plan

  assert {
    condition     = alltrue([for k, v in local.compute_map : v.monitoring_advanced_enabled == null])
    error_message = "Without an override, every slot must keep the launch template default."
  }
}

# Detailed monitoring is set per slot, so only the drained standby changes.
run "standby_monitoring_change_leaves_active_slot_unchanged" {
  command = plan

  variables {
    monitoring_advanced_enabled_by_slot = { green = false }
  }

  assert {
    condition     = local.compute_map["mem_4_green"].monitoring_advanced_enabled == false && local.compute_map["mem_8_green"].monitoring_advanced_enabled == false
    error_message = "The standby slots must turn detailed monitoring off."
  }
  assert {
    condition     = local.compute_map["mem_4_blue"].monitoring_advanced_enabled == null && local.compute_map["mem_8_blue"].monitoring_advanced_enabled == null
    error_message = "The active slots must keep the launch template default."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].compute_key_active == "mem_4_blue" && output.data.queue_map["mem_8"].compute_key_active == "mem_8_blue"
    error_message = "The queues must keep targeting the active CEs."
  }
}

run "allocation_defaults_preserve_queue_settings_and_shared_defaults" {
  command = plan

  variables {
    queue_map = {
      mem_4 = {
        instance_allocation_strategy = "SPOT_CAPACITY_OPTIMIZED"
        instance_allocation_type     = "SPOT"
        instance_type                = "m6g.medium"
      }
      mem_8 = {
        instance_type = "r6g.medium"
      }
    }
  }

  assert {
    condition     = module.compute.data["mem_4_blue"].instance_allocation_type == "SPOT" && module.compute.data["mem_4_blue"].instance_allocation_strategy == "SPOT_CAPACITY_OPTIMIZED" && module.compute.data["mem_4_green"].instance_allocation_type == "SPOT" && module.compute.data["mem_4_green"].instance_allocation_strategy == "SPOT_CAPACITY_OPTIMIZED"
    error_message = "Without a slot override, both slots of a queue with explicit allocation settings must keep them."
  }
  assert {
    condition     = module.compute.data["mem_8_blue"].instance_allocation_type == "EC2" && module.compute.data["mem_8_blue"].instance_allocation_strategy == "BEST_FIT" && module.compute.data["mem_8_green"].instance_allocation_type == "EC2" && module.compute.data["mem_8_green"].instance_allocation_strategy == "BEST_FIT"
    error_message = "Without a slot or queue override, both slots must inherit the shared allocation defaults."
  }
}

# Allocation is set per slot, so only the drained standby changes.
run "standby_allocation_override_applies_only_to_green_across_queues" {
  command = plan

  variables {
    instance_allocation_by_slot = {
      green = {
        strategy = "SPOT_PRICE_CAPACITY_OPTIMIZED"
        type     = "SPOT"
      }
    }
    queue_map = {
      mem_4 = {
        instance_allocation_strategy = "SPOT_CAPACITY_OPTIMIZED"
        instance_allocation_type     = "SPOT"
        instance_type                = "m6g.medium"
      }
      mem_8 = {
        instance_type = "r6g.medium"
      }
    }
  }

  assert {
    condition     = module.compute.data["mem_4_green"].instance_allocation_type == "SPOT" && module.compute.data["mem_4_green"].instance_allocation_strategy == "SPOT_PRICE_CAPACITY_OPTIMIZED" && module.compute.data["mem_8_green"].instance_allocation_type == "SPOT" && module.compute.data["mem_8_green"].instance_allocation_strategy == "SPOT_PRICE_CAPACITY_OPTIMIZED"
    error_message = "The green allocation override must apply SPOT and SPOT_PRICE_CAPACITY_OPTIMIZED across all queues."
  }
  assert {
    condition     = module.compute.data["mem_4_blue"].instance_allocation_type == "SPOT" && module.compute.data["mem_4_blue"].instance_allocation_strategy == "SPOT_CAPACITY_OPTIMIZED"
    error_message = "The blue slot must preserve a queue's explicit allocation settings."
  }
  assert {
    condition     = module.compute.data["mem_8_blue"].instance_allocation_type == "EC2" && module.compute.data["mem_8_blue"].instance_allocation_strategy == "BEST_FIT"
    error_message = "The blue slot must preserve the shared allocation defaults when a queue sets none."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].compute_key_active == "mem_4_blue" && output.data.queue_map["mem_8"].compute_key_active == "mem_8_blue"
    error_message = "The queues must keep targeting the active blue CEs."
  }
}

# A queue's own settings override the defaults, so one queue can be updated alone.
run "queue_settings_override_the_defaults" {
  command = plan

  variables {
    queue_map = {
      mem_4 = {
        image_id_green = "ami-0000000000000000c"
        instance_type  = "m6g.medium"
        max_instances  = 8
        slot_active    = "green"
      }
      mem_8 = {
        instance_type = "r6g.medium"
      }
    }
  }

  assert {
    condition     = local.compute_map["mem_4_green"].image_id == "ami-0000000000000000c"
    error_message = "The queue's own AMI must win over the default."
  }
  assert {
    condition     = local.compute_map["mem_8_green"].image_id == "ami-0000000000000000b"
    error_message = "Other queues must keep the default AMIs."
  }
  assert {
    condition     = module.compute.data["mem_4_blue"].max_instances == 8 && module.compute.data["mem_4_green"].max_instances == 8 && module.compute.data["mem_8_blue"].max_instances == 64
    error_message = "A queue's compute settings must reach both its CEs and no others."
  }
  assert {
    condition     = output.data.queue_map["mem_4"].compute_key_active == "mem_4_green" && output.data.queue_map["mem_8"].compute_key_active == "mem_8_blue"
    error_message = "Only the queue that sets slot_active may switch."
  }
}

# Step 2 of an update: switching slots moves only the queue targets.
run "switching_slots_retargets_the_queues_only" {
  command = plan

  variables {
    slot_active_default = "green"
  }

  assert {
    condition     = output.data.queue_map["mem_4"].compute_key_active == "mem_4_green" && output.data.queue_map["mem_8"].compute_key_active == "mem_8_green"
    error_message = "The queues must target green."
  }
  assert {
    condition     = local.compute_map["mem_4_blue"].image_id == "ami-0000000000000000a" && local.compute_map["mem_4_green"].image_id == "ami-0000000000000000b"
    error_message = "Switching slots must not change any CE."
  }
}

run "active_slot_must_be_enabled" {
  command = plan

  variables {
    slot_active_default = "green"
    slot_enabled_list   = ["blue"]
  }

  expect_failures = [var.slot_active_default]
}

run "queue_active_slot_must_be_enabled" {
  command = plan

  variables {
    queue_map = {
      mem_4 = {
        instance_type = "m6g.medium"
        slot_active   = "green"
      }
    }
    slot_enabled_list = ["blue"]
  }

  expect_failures = [var.queue_map]
}

run "enabled_slot_needs_a_pinned_ami" {
  command = plan

  variables {
    image_id_green_default = null
  }

  expect_failures = [output.data]
}

run "queue_needs_an_instance_type" {
  command = plan

  variables {
    queue_map = {
      mem_4 = {
        instance_type = null
      }
    }
  }

  expect_failures = [output.data]
}

run "unknown_slots_are_rejected" {
  command = plan

  variables {
    slot_enabled_list = ["blue", "red"]
  }

  expect_failures = [var.slot_enabled_list]
}

run "unknown_active_slot_is_rejected" {
  command = plan

  variables {
    slot_active_default = "red"
  }

  expect_failures = [var.slot_active_default]
}
