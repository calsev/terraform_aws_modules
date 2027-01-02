# An app's first release: one apply, then one pipeline run. The service has no tasks until
# the tag it runs is published, and the deploy stage sets the configured count. The pipeline
# module is real, so its output shows the assembled stages.

mock_provider "aws" {
  override_during = plan

  mock_resource "aws_ecs_task_definition" {
    defaults = {
      arn = "arn:aws:ecs:region:123456789012:task-definition/app:7"
    }
  }
}

mock_provider "local" {
  override_during = plan
}

mock_provider "random" {
  override_during = plan
}

override_module {
  target = module.code_build
  outputs = {
    data = {
      api = {
        build_map = {
          pipe_deploy                 = { name_effective = "unused" }
          pipe_post_deploy_migrations = { name_effective = "unused" }
        }
      }
    }
  }
}

override_module {
  target  = module.code_build_role
  outputs = { data = { iam_role_arn = "unused" } }
}

override_module {
  target  = module.code_pipe.module.code_pipe_role
  outputs = { data = { iam_role_arn = "arn:aws:iam::123456789012:role/pipe" } }
}

override_module {
  target = module.code_pipe.module.code_pipe.module.webhook_secret
  outputs = {
    data       = { api_webhook = {} }
    secret_map = { api_webhook = "unused" }
  }
}

override_module {
  target  = module.codedeploy_app
  outputs = { data = { api = { name_effective = "unused" } } }
}

override_module {
  target  = module.codedeploy_config
  outputs = { data = { api = {} } }
}

override_module {
  target  = module.codedeploy_group
  outputs = { data = { api = { name_effective = "unused" } } }
}

override_module {
  target = module.ecs_cluster
  outputs = {
    data = {
      api = {
        capability_type        = "EC2"
        capacity_provider_name = "unused"
        ecs_cluster_arn        = "arn:aws:ecs:region:123456789012:cluster/app"
        instance_template      = { instance_type_memory_gib = 4, instance_type_num_vcpu = 2 }
        name_effective         = "unused"
      }
    }
  }
}

override_module {
  target = module.ecs_service
  outputs = {
    data = {
      api = {
        elb_target_map = {
          api_blue  = { container_name = "unused", container_port = 80 }
          api_green = { container_name = "unused", container_port = 80 }
        }
        name_effective = "unused"
        network_mode   = "bridge"
      }
    }
  }
}

override_module {
  target  = module.ecs_task.module.task_role
  outputs = { data = { iam_role_arn = "arn:aws:iam::123456789012:role/app" } }
}

override_module {
  target = module.ecs_task.module.task_log
  outputs = {
    data = {
      api = {
        log_group_arn  = "arn:aws:logs:region:123456789012:log-group:app"
        log_group_name = "app"
      }
    }
  }
}

override_module {
  target  = module.image_build.module.image_build_role
  outputs = { data = { iam_role_arn = "arn:aws:iam::123456789012:role/image" } }
}

override_data {
  target = data.aws_ecr_images.app_image
  values = { image_ids = [{ image_digest = "sha256:1", image_tag = "other" }, { image_digest = "sha256:2", image_tag = null }] }
}

override_module {
  target  = module.service_deploy_policy
  outputs = { data = { api = { policy_map = { read_write = { iam_policy_arn = "unused" } } } } }
}

variables {
  app_map = {
    api = {
      build_stage_list = []
      container_definition_map = {
        server = {}
      }
    }
  }
  build_image_tag_base_default            = "stg"
  build_image_ecr_repo_key_default        = "app"
  build_image_docker_context_path_default = "app/api"
  service_desired_count_default           = 2
  ecr_data_map = {
    app = {
      policy_map = {}
      repo_url   = "123456789012.dkr.ecr.region.amazonaws.com/app"
    }
  }
  ci_cd_account_data = {
    bucket = {
      name_effective = "artifact"
      policy         = { policy_map = {} }
    }
    code_star = {
      connection = {
        github = {
          connection_arn = "arn:aws:codestar-connections:us-east-1:123456789012:connection/test"
          policy_map     = {}
        }
      }
    }
    log    = { log_group_name = "unused", policy_map = {} }
    policy = { vpc_net = { iam_policy_arn = "unused" } }
    role = {
      build  = { basic = { iam_role_arn = "unused" } }
      deploy = { ecs = { iam_role_arn = "unused" } }
    }
  }
  ci_cd_build_data_map = {}
  dns_data = {
    domain_to_dns_zone_map = {}
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {
      us-east-1 = {
        "api.example.com" = {
          certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/api"
          name_simple     = "api.example.com"
        }
      }
    }
  }
  elb_data_map = {
    main = {
      elb_arn            = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/main/1"
      elb_dns_name       = "main.example.com"
      elb_dns_zone_id    = "Z1"
      load_balancer_type = "application"
      port_to_protocol_to_listener_map = {
        for port in ["443", "8443"] : port => {
          HTTPS = {
            elb_listener_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:listener/app/main/1/${port}"
          }
        }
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
  listener_acm_certificate_key_default = "api.example.com"
  listener_dns_alias_enabled_default   = false
  listener_elb_key_default             = "main"
  monitor_data = {
    alert = { topic_map = {} }
    failure_alert = {
      batch_job  = { event_rule_arn = "batch-rule", event_target_arn = "batch-target" }
      codedeploy = { event_rule_arn = "codedeploy-rule", event_target_arn = "codedeploy-target" }
      ecs_task   = { event_rule_arn = "ecs-rule", event_target_arn = "ecs-target" }
    }
    ecs_ssm_param_map = {
      cpu = { name_effective = "unused", policy_map = {} }
      gpu = { name_effective = "unused", policy_map = {} }
    }
  }
  pipe_source_code_star_connection_key_default = "github"
  pipe_source_repository_id_default            = "example/app"
  rule_priority_default                        = 22000
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "stg"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-stg-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
  vpc_data_map = {
    main = {
      name_simple           = "main"
      security_group_id_map = {}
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
      vpc_cidr_block       = "10.0.0.0/21"
      vpc_id               = "vpc-1"
      vpc_ipv6_cidr_block  = "unused"
    }
  }
  vpc_key_default = "main"
}

run "a_rolling_service_waits_for_its_image" {
  command = plan

  variables {
    service_deployment_controller_type_default = "ECS"
  }

  assert {
    condition     = local.create_service_map["api"].desired_count == 0
    error_message = "A service whose image tag does not exist must get no tasks."
  }
  assert {
    condition     = data.aws_ecr_images.app_image["api"].repository_name == "app" && data.aws_ecr_images.app_image["api"].registry_id == "123456789012"
    error_message = "The tag must be looked up in the app's own repository."
  }
  assert {
    condition     = length(regexall("aws ecs update-service --cluster unused --service unused .*--desired-count 2 ", one([for command in yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec).phases.build.commands : command if strcontains(command, "update-service")]))) == 1
    error_message = "The deploy stage must set the configured count, whatever the service has now."
  }
  assert {
    condition     = length(local_file.deploy_script) + length(local_file.deploy_spec) == 0
    error_message = "A rolling deploy stage must need no generated file."
  }
}

run "a_rolling_service_with_its_image_gets_the_configured_count" {
  command = plan

  override_data {
    target = data.aws_ecr_images.app_image
    values = { image_ids = [{ image_digest = "sha256:1", image_tag = "other" }, { image_digest = "sha256:2", image_tag = "stg" }] }
  }

  variables {
    service_deployment_controller_type_default = "ECS"
  }

  assert {
    condition     = local.create_service_map["api"].desired_count == 2
    error_message = "A service whose image tag exists must get the configured count."
  }
}

run "a_rolling_service_in_an_empty_repository_waits_for_its_image" {
  command = plan

  # The provider reads a repository with no images as null. A mock cannot return a null list
  # (Terraform 1.14 crashes on one), so this checks the empty list, and a live plan against an
  # empty repository checks the null.
  override_data {
    target = data.aws_ecr_images.app_image
    values = { image_ids = [] }
  }

  variables {
    service_deployment_controller_type_default = "ECS"
  }

  assert {
    condition     = local.create_service_map["api"].desired_count == 0
    error_message = "A service whose repository holds no image must get no tasks."
  }
}

run "an_image_of_another_origin_needs_no_tag" {
  command = plan

  variables {
    app_map = {
      api = {
        build_stage_list         = []
        container_definition_map = { server = { image = "public.ecr.aws/nginx/nginx:latest" } }
      }
    }
    service_deployment_controller_type_default = "ECS"
  }

  assert {
    condition     = local.create_service_map["api"].desired_count == 2
    error_message = "A service that runs no image of the app's repository must get the configured count."
  }
}

run "a_daemon_service_has_no_count_to_set" {
  command = plan

  variables {
    service_deployment_controller_type_default = "ECS"
    service_scheduling_strategy_default        = "DAEMON"
  }

  assert {
    condition     = !strcontains(jsonencode(yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec)), "--desired-count")
    error_message = "ECS refuses a count for a DAEMON service."
  }
}

run "a_codedeploy_release_sets_the_configured_count" {
  command = plan

  variables {
    app_path_repo_root_to_spec_directory_default = "spec"
    app_path_terraform_app_to_repo_root_default  = "../../.."
  }

  assert {
    condition     = local.create_service_map["api"].desired_count == 0
    error_message = "A CodeDeploy service must also wait for its image."
  }
  assert {
    condition = (
      yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec).env.variables.RELEASE_DESIRED_COUNT == "2" &&
      yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec).env.variables.RELEASE_CLUSTER == "unused" &&
      yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec).env.variables.RELEASE_SERVICE == "unused"
    )
    error_message = "The release must know the service and its configured count."
  }
}

run "a_rolling_app_cannot_wait_for_old_tasks" {
  command = plan

  variables {
    app_map = {
      api = {
        build_stage_list         = []
        container_definition_map = { server = {} }
        post_deploy_task_map = {
          migrations = {
            command_list                   = ["migrate"]
            wait_for_old_tasks             = true
            wait_for_old_tasks_image_label = "example.image.build_id"
          }
        }
      }
    }
    service_deployment_controller_type_default = "ECS"
  }

  expect_failures = [output.data]
}

run "a_callers_approval_holds_the_image_build" {
  command = plan

  variables {
    app_map = {
      api = {
        build_stage_list = [
          {
            action_map = {
              Approve = {
                category            = "Approval"
                configuration       = { CustomData = "Waits" }
                input_artifact_list = []
                owner               = "AWS"
                provider            = "Manual"
                version             = "1"
              }
            }
            name = "Gate"
          },
        ]
        container_definition_map = { server = {} }
      }
    }
    service_deployment_controller_type_default = "ECS"
  }

  assert {
    condition     = join(" > ", slice([for stage in module.code_pipe.data["api"].code_pipe.stage_list : stage.name], 0, 2)) == "Gate > ImageBuild"
    error_message = "An approval last in build_stage_list must run just before ImageBuild."
  }

  assert {
    condition = (
      module.code_pipe.data["api"].code_pipe.stage_list[0].action_map.Approve.category == "Approval" &&
      module.code_pipe.data["api"].code_pipe.stage_list[0].action_map.Approve.provider == "Manual" &&
      module.code_pipe.data["api"].code_pipe.stage_list[0].action_map.Approve.configuration == tomap({ CustomData = "Waits" }) &&
      length(module.code_pipe.data["api"].code_pipe.stage_list[0].action_map.Approve.input_artifact_list) == 0
    )
    error_message = "The caller's approval must reach the pipeline unchanged, with no input artifact."
  }
}
