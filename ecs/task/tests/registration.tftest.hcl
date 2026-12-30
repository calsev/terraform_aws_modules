mock_provider "aws" {
  override_during = plan
}

override_module {
  target  = module.task_role
  outputs = { data = { iam_role_arn = "arn:aws:iam::123456789012:role/app" } }
}

override_module {
  target = module.task_log
  outputs = {
    data = {
      app = {
        log_group_arn  = "arn:aws:logs:region:123456789012:log-group:app"
        log_group_name = "app"
      }
    }
  }
}

variables {
  ecs_cluster_data = {
    app = {
      capability_type = "EC2"
      ecs_cluster_arn = "arn:aws:ecs:region:123456789012:cluster/app"
      instance_template = {
        instance_type_memory_gib = 4
        instance_type_num_vcpu   = 2
      }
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
    iam_role_arn_ecs_task_execution     = "arn:aws:iam::123456789012:role/task-execution"
    iam_role_arn_rds_monitor            = "unused"
    key_pair_map                        = {}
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
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "region"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-dev-region"
    service_resource_access_action = {}
    tags                           = {}
  }
  task_container_entry_point_default = null
  task_container_username_default    = null
  task_map = {
    app = {
      resource_memory_gib = 2
      # ECS Exec adds Docker volumes with empty driver options and labels.
      ecs_exec_enabled = true
      docker_volume_map = {
        cache = {
          auto_provision_enabled = false
          driver_option_map      = { type = "tmpfs" }
          label_map              = { purpose = "cache" }
          scope                  = "shared"
        }
      }
      efs_volume_map = {
        data = {
          authorization_access_point_id = "fsap-0123456789abcdef0"
          file_system_id                = "fs-0123456789abcdef0"
          transit_encryption_port       = "2999"
        }
        plain = {
          authorization_iam_enabled  = false
          file_system_id             = "fs-0fedcba9876543210"
          root_directory             = "/exports"
          transit_encryption_enabled = false
        }
      }
      host_volume_map = {
        docker_socket = { host_path = "/var/run/docker.sock" }
        scratch       = {}
      }
      container_definition_map = {
        server = {
          image = "123456789012.dkr.ecr.region.amazonaws.com/app:dev"
        }
        worker = {
          command_list = ["run"]
          entry_point  = ["/bin/sh", "-c"]
          hostname     = "worker"
          username     = "worker"
        }
      }
    }
  }
}

# The deploy tests validate this payload against the AWS CLI's parameter rules
# (ci_cd/tests/infra/test_ecs_app_deploy_release.py).
run "registration_matches_the_validated_payload" {
  command = plan

  assert {
    condition     = jsonencode(output.registration["app"]) == jsonencode(jsondecode(file("${path.module}/tests/registration_payload.json")))
    error_message = "The registration payload must match tests/registration_payload.json."
  }
}

run "registration_omits_null_container_fields" {
  command = plan

  assert {
    condition = alltrue([
      for item in output.registration["app"].containerDefinitions : alltrue([
        for value in values(item) : value != null
      ])
    ])
    error_message = "The task registration payload must omit null container fields."
  }

  assert {
    condition = (
      !contains(keys(one([for item in output.registration["app"].containerDefinitions : item if item.name == "server"])), "command") &&
      !contains(keys(one([for item in output.registration["app"].containerDefinitions : item if item.name == "server"])), "entryPoint") &&
      !contains(keys(one([for item in output.registration["app"].containerDefinitions : item if item.name == "server"])), "hostname") &&
      !contains(keys(one([for item in output.registration["app"].containerDefinitions : item if item.name == "server"])), "user")
    )
    error_message = "Unset optional container fields must be absent from the registration payload."
  }

  assert {
    condition = (
      tolist(one([for item in output.registration["app"].containerDefinitions : item.command if item.name == "worker"])) == tolist(["run"]) &&
      tolist(one([for item in output.registration["app"].containerDefinitions : item.entryPoint if item.name == "worker"])) == tolist(["/bin/sh", "-c"]) &&
      one([for item in output.registration["app"].containerDefinitions : item.hostname if item.name == "worker"]) == "worker" &&
      one([for item in output.registration["app"].containerDefinitions : item.user if item.name == "worker"]) == "worker"
    )
    error_message = "Configured optional container fields must be preserved in the registration payload."
  }

  assert {
    condition     = aws_ecs_task_definition.this_task["app"].container_definitions == jsonencode(local.lx_map["app"].container_definition_list)
    error_message = "Normalization must stay at registration_map without changing the Terraform-managed task definition resource."
  }
}

