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

# Mock the cluster, service and pipeline resources. Exercise the listener rules,
# generated deployment configuration and task definition in the plan.
override_module {
  target  = module.code_build
  outputs = { data = { api = { build_map = { pipe_deploy = { name_effective = "unused" } } } } }
}

override_module {
  target  = module.code_build_role
  outputs = { data = { iam_role_arn = "unused" } }
}

override_module {
  target  = module.code_pipe
  outputs = { data = { api = {} } }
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
  target  = module.image_build.module.apply_gate
  outputs = { data = { stage_list = [] } }
}

override_module {
  target  = module.image_build.module.image_build_role
  outputs = { data = { iam_role_arn = "arn:aws:iam::123456789012:role/image" } }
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
  build_image_tag_base_default             = "stg"
  build_image_ecr_repo_key_default         = "app"
  build_source_build_spec_image_default    = "ci_cd/spec/image_deploy.yml"
  build_source_build_spec_manifest_default = "ci_cd/spec/image_manifest.yml"
  ecr_data_map = {
    app = {
      policy_map = {}
      repo_url   = "123456789012.dkr.ecr.region.amazonaws.com/app"
    }
  }
  app_path_repo_root_to_spec_directory_default = "spec"
  app_path_terraform_app_to_repo_root_default  = "../../.."
  ci_cd_account_data = {
    bucket = {
      name_effective = "artifact"
      policy         = { policy_map = {} }
    }
    code_star = { connection = {} }
    log       = { log_group_name = "unused", policy_map = {} }
    policy    = { vpc_net = { iam_policy_arn = "unused" } }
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
  rule_priority_default = 22000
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

run "complete_after_service" {
  command = plan

  assert {
    condition = (
      join(" > ", [for stage in local.create_cicd_pipe_map["api"].deploy_stage_list : stage.name]) == "ImageBuild > ImageManifest > ImageComplete" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.Deploy.configuration_build_project_key == "pipe_image_manifest" &&
      local.create_ci_cd_image_map["api"].export_deploy_digest &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.ServiceDeployCodeDeployTrigger.run_order == 2
    )
    error_message = "The portal must publish and deploy under one stage lock before recording success."
  }

  assert {
    condition     = local.release_tag["api"] == "deployed-stg-unused"
    error_message = "The retention tag must be deployed-<env>-<service>, outside the environment lifecycle rules."
  }

  assert {
    condition     = local.create_cicd_pipe_map["api"].execution_mode == null
    error_message = "A service without migrations needs only the stage lock."
  }
}

run "staging_groups_deploy_for_its_own_image_tag" {
  command = plan

  variables {
    build_image_tag_base_default = "staging"
    std_map                      = merge(var.std_map, { env = "staging" })
  }

  assert {
    condition     = contains(keys(local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map), "ServiceDeployCodeDeployTrigger")
    error_message = "A matching staging image tag must deploy under the ImageManifest stage lock."
  }
}

run "staging_keeps_deploy_separate_for_another_image_tag" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "staging" })
  }

  assert {
    condition     = local.create_cicd_pipe_map["api"].deploy_stage_list[2].name == "ServiceDeploy"
    error_message = "A staging pipeline using a different tag must have a separate deploy stage."
  }
}

run "production_keeps_separate_stages" {
  command = plan

  variables {
    build_image_tag_base_default = "prd"
    std_map = {
      access_title_map               = {}
      aws_account_id                 = "123456789012"
      aws_region_name                = "us-east-1"
      config_name                    = "test"
      env                            = "prd"
      iam_partition                  = "aws"
      name_replace_regex             = "/[^a-zA-Z0-9-]/"
      resource_name_prefix           = "app-test-"
      resource_name_suffix           = "-prd-usea1"
      service_resource_access_action = {}
      tags                           = {}
    }
  }

  override_module {
    target = module.image_build
    outputs = {
      data = {
        api = {
          build_map             = {}
          build_stage_list      = [{ name = "ImageManifest", action_map = { Deploy = { configuration_build_project_key = "pipe_image_manifest" } } }]
          completion_stage_list = []
        }
      }
    }
  }

  assert {
    condition = (
      join(" > ", [for stage in local.create_cicd_pipe_map["api"].deploy_stage_list : stage.name]) == "ImageManifest > ServiceDeploy" &&
      local.create_ci_cd_image_map["api"].export_deploy_digest &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.CodeDeployTrigger.configuration_build_environment_map.RELEASE_PUBLISHED_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}"
    )
    error_message = "The production portal must still discover ImageManifest and ServiceDeploy separately."
  }

  assert {
    condition     = local.release_tag["api"] == "deployed-prd-unused"
    error_message = "The retention tag must be deployed-<env>-<service>, outside the environment lifecycle rules."
  }

  assert {
    condition     = local.create_cicd_pipe_map["api"].execution_mode == null
    error_message = "A pipeline without completion or deploy tasks keeps the default mode."
  }
}

run "com_deploy_uses_the_manifest_digest_from_its_own_execution" {
  command = plan

  variables {
    build_image_environment_key_prefix_default = "BUILD_"
    build_image_tag_base_default               = "com"
    std_map = {
      access_title_map               = {}
      aws_account_id                 = "123456789012"
      aws_region_name                = "us-east-1"
      config_name                    = "test"
      env                            = "com"
      iam_partition                  = "aws"
      name_replace_regex             = "/[^a-zA-Z0-9-]/"
      resource_name_prefix           = "app-test-"
      resource_name_suffix           = "-com-usea1"
      service_resource_access_action = {}
      tags                           = {}
    }
  }

  assert {
    condition = (
      [for stage in local.create_cicd_pipe_map["api"].deploy_stage_list : stage.name] == ["ImageBuild", "ImageManifest", "ServiceDeploy"] &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.Deploy.configuration_build_project_key == "pipe_image_manifest" &&
      module.image_build.data["api"].build_map["pipe_image_manifest"].source_build_spec.env["exported-variables"] == ["PUBLISHED_DIGEST"] &&
      module.image_build.data["api"].build_map["pipe_image_manifest"].environment_variable_map.BUILD_TAG.value == "com" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[2].action_map.CodeDeployTrigger.configuration_build_environment_map.RELEASE_PUBLISHED_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}"
    )
    error_message = "The com ImageManifest action must run the applied digest-exporting buildspec and pass its output to ServiceDeploy."
  }
}

run "backend_migrates_before_service" {
  command = plan

  variables {
    app_map = {
      api = {
        build_stage_list         = []
        container_definition_map = { server = {} }
        pre_deploy_task_map      = { migrations = { command_list = ["migrate"] } }
      }
    }
  }

  assert {
    condition = (
      join(" > ", [for stage in local.create_cicd_pipe_map["api"].deploy_stage_list : stage.name]) == "ImageBuild > ImageManifest > ImageComplete" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PrepareDeployRegister.run_order == 2 &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PreDeployMigrations.run_order == 3 &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.ServiceDeployCodeDeployTrigger.run_order == 4 &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PrepareDeployRegister.configuration_build_environment_map.RELEASE_PUBLISHED_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PrepareDeployRegister.configuration_build_environment_map.RELEASE_PREPARE.value == "true" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PreDeployMigrations.configuration_build_environment_map.RELEASE_TASK_DEFINITION.value == "#{ImageManifestPrepareDeployRegister.PINNED_TASK_DEFINITION}" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.ServiceDeployCodeDeployTrigger.configuration_build_environment_map.RELEASE_TASK_DEFINITION.value == "#{ImageManifestPrepareDeployRegister.PINNED_TASK_DEFINITION}" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.ServiceDeployCodeDeployTrigger.configuration_build_environment_map.RELEASE_PUBLISHED_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}" &&
      local.create_cicd_pipe_map["api"].execution_mode == "QUEUED"
    )
    error_message = "Backend migrations must finish before the service starts using the new image."
  }
}

run "the_release_build_outlasts_codedeploy" {
  command = plan

  variables {
    deployment_blue_green_timeout_action_default = "STOP_DEPLOYMENT"
    app_map = {
      api = {
        blue_green_termination_wait_minutes = 10
        blue_green_timeout_wait_minutes     = 20
        build_stage_list                    = []
        container_definition_map            = { server = {} }
      }
    }
  }

  assert {
    condition = (
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.ServiceDeployCodeDeployTrigger.configuration_build_project_key == "pipe_deploy" &&
      # Setup 5, the replacement task set's 60, the ready wait 20, termination 10, then 15
      # for the traffic shift and the retention tag's retries
      local.create_ci_cd_build_map["api"].build_map.pipe_deploy.build_timeout_minutes == 110
    )
    error_message = "The ServiceDeploy build must outlast every CodeDeploy wait before it writes the retention tag."
  }
}

run "dev_migrations_and_deploy_share_the_prepared_revision" {
  command = plan

  variables {
    build_image_tag_base_default    = "dev"
    std_map                         = merge(var.std_map, { env = "dev" })
    task_container_username_default = null
    app_map = {
      api = {
        build_stage_list = []
        container_definition_map = {
          server  = { environment_map = { FROM_APPLY = "updated" } }
          sidecar = { image = "example.com/sidecar:dev", username = "sidecar" }
        }
        pre_deploy_task_map = { migrations = { container_key = "server", command_list = ["migrate"] } }
        resource_memory_gib = 2
      }
    }
  }

  override_module {
    target = module.image_build
    outputs = {
      data = {
        api = {
          build_map = {}
          build_stage_list = [
            { name = "ImageBuild", action_map = { Amd = { configuration_build_project_key = "pipe_image_amd" } } },
            { name = "ImageManifest", action_map = { Deploy = { configuration_build_project_key = "pipe_image_manifest" } } },
          ]
          completion_stage_list = []
        }
      }
    }
  }

  assert {
    condition = (
      join(" > ", [for stage in local.create_cicd_pipe_map["api"].deploy_stage_list : stage.name]) == "ImageBuild > ImageManifest > PrepareDeploy > PreDeploy > ServiceDeploy" &&
      local.create_ci_cd_image_map["api"].export_deploy_digest &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[2].action_map.Register.configuration_build_environment_map.RELEASE_PUBLISHED_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[2].action_map.Register.configuration_build_environment_map.RELEASE_PREPARE.value == "true" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[3].action_map.Migrations.configuration_build_environment_map.RELEASE_TASK_DEFINITION.value == "#{PrepareDeployRegister.PINNED_TASK_DEFINITION}" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[4].action_map.CodeDeployTrigger.configuration_build_environment_map.RELEASE_TASK_DEFINITION.value == "#{PrepareDeployRegister.PINNED_TASK_DEFINITION}" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[4].action_map.CodeDeployTrigger.configuration_build_environment_map.RELEASE_PUBLISHED_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}"
    )
    error_message = "PrepareDeploy must get the manifest digest and succeed before PreDeploy and ServiceDeploy use its revision."
  }

  assert {
    condition = try(
      local.create_cicd_pipe_map["api"].deploy_stage_list[2].action_map.Register.configuration_build_project_key == "pipe_prepare_deploy" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[4].action_map.CodeDeployTrigger.configuration_build_project_key == "pipe_deploy" &&
      local.create_ci_cd_build_map["api"].build_map.pipe_deploy.concurrent_build_limit == 1 &&
      local.create_ci_cd_build_map["api"].build_map.pipe_prepare_deploy.concurrent_build_limit == null &&
      local.create_ci_cd_build_map["api"].build_map.pipe_prepare_deploy.source_build_spec == local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec,
      false,
    )
    error_message = "PrepareDeploy needs its own project using the release buildspec so only ServiceDeploy has a one-build limit."
  }

  assert {
    condition     = local.create_ci_cd_build_map["api"].build_map.pipe_deploy.build_timeout_minutes == 80
    error_message = "By default the ServiceDeploy build must have 80 minutes: setup, CodeDeploy's 60-minute replacement wait, the traffic shift and the retention tag's retries."
  }

  assert {
    condition = (
      module.ecs_task.registration["api"].memory == "2048" &&
      one([for item in module.ecs_task.registration["api"].containerDefinitions : item.image if item.name == "sidecar"]) == "example.com/sidecar:dev" &&
      one([for item in module.ecs_task.registration["api"].containerDefinitions : item.user if item.name == "sidecar"]) == "sidecar" &&
      one(flatten([for item in module.ecs_task.registration["api"].containerDefinitions : [for entry in item.environment : entry.value if entry.name == "FROM_APPLY"] if item.name == "server"])) == "updated" &&
      alltrue([for item in module.ecs_task.registration["api"].containerDefinitions : alltrue([for value in values(item) : value != null])]) &&
      !contains(keys(one([for item in module.ecs_task.registration["api"].containerDefinitions : item if item.name == "server"])), "command") &&
      !contains(keys(one([for item in module.ecs_task.registration["api"].containerDefinitions : item if item.name == "server"])), "entryPoint") &&
      !contains(keys(one([for item in module.ecs_task.registration["api"].containerDefinitions : item if item.name == "server"])), "hostname") &&
      !contains(keys(one([for item in module.ecs_task.registration["api"].containerDefinitions : item if item.name == "server"])), "user") &&
      contains(yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec).env["exported-variables"], "PINNED_TASK_DEFINITION") &&
      strcontains(
        yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_deploy.source_build_spec).phases.build.commands[0],
        base64gzip(jsonencode(module.ecs_task.registration["api"])),
      )
    )
    error_message = "The deployment project must package a registration payload with no null container fields from the Terraform task resource."
  }
}

run "chat_migrates_after_service" {
  command = plan

  variables {
    app_map = {
      api = {
        build_stage_list         = []
        container_definition_map = { server = {} }
        post_deploy_task_map     = { insights_migrations = { command_list = ["cleanup"] } }
      }
    }
  }

  assert {
    condition = (
      join(" > ", [for stage in local.create_cicd_pipe_map["api"].deploy_stage_list : stage.name]) == "ImageBuild > ImageManifest > ImageComplete" &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.ServiceDeployCodeDeployTrigger.run_order == 2 &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PostDeployInsightsMigrations.run_order == 3 &&
      local.create_cicd_pipe_map["api"].deploy_stage_list[1].action_map.PostDeployInsightsMigrations.configuration_build_environment_map.RELEASE_TASK_DEFINITION.value == "#{ImageManifestServiceDeployCodeDeployTrigger.PINNED_TASK_DEFINITION}" &&
      local.create_cicd_pipe_map["api"].execution_mode == "QUEUED"
    )
    error_message = "Chat must finish its migration after deploying and before releasing the manifest stage."
  }
}

run "a_waiting_post_deploy_task_requires_an_image_label" {
  command = plan

  variables {
    app_map = {
      api = {
        build_stage_list         = []
        container_definition_map = { server = {} }
        post_deploy_task_map = {
          migrations = {
            command_list       = ["migrate"]
            wait_for_old_tasks = true
          }
        }
      }
    }
  }

  expect_failures = [var.app_map]
}

# The label is substituted verbatim into the helper's Python source
run "a_waiting_post_deploy_task_refuses_a_label_that_could_break_the_helper" {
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
            wait_for_old_tasks_image_label = "build\"id"
          }
        }
      }
    }
  }

  expect_failures = [var.app_map]
}

run "a_waiting_post_deploy_task_embeds_its_image_label" {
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
  }

  assert {
    condition = strcontains(
      yamldecode(local.create_ci_cd_build_map["api"].build_map.pipe_post_deploy_migrations.source_build_spec).phases.build.commands[0],
      base64gzip(replace(file("${path.module}/wait_for_old_tasks.py"), "__IMAGE_BUILD_LABEL__", "example.image.build_id")),
    )
    error_message = "The embedded helper must contain the configured image label."
  }

  assert {
    condition     = !contains(keys(output.data["api"].post_deploy_task_map["migrations"]), "wait_for_old_tasks_image_label")
    error_message = "The exported task configuration must keep its existing fields."
  }
}

run "an_app_lists_its_hosts_and_a_path_expression" {
  command = plan

  variables {
    rule_condition_map_default = {
      host_match = { host_header_pattern_list = ["api.example.com", "api.example.org"] }
      path_match = { path_regex_list = ["^/(one|two/v1)/.*$"] }
    }
  }

  assert {
    condition     = toset(keys(output.data["api"].elb_listener_map)) == toset(["api_blue", "api_green"])
    error_message = "Each listener must have one rule, for CodeDeploy to switch."
  }
  assert {
    condition     = alltrue([for v in output.data["api"].elb_listener_map : tolist(v.rule_condition_map["host_match"].host_header_pattern_list) == tolist(["api.example.com", "api.example.org"])])
    error_message = "The listed hosts must replace the certificate's."
  }
  assert {
    condition     = alltrue([for v in output.data["api"].elb_listener_map : tolist(v.rule_condition_map["path_match"].path_regex_list) == tolist(["^/(one|two/v1)/.*$"]) && length(v.rule_condition_map) == 2])
    error_message = "The path expression must be the only other condition."
  }
  assert {
    condition     = alltrue([for k, v in output.data["api"].elb_listener_map : v.rule_priority == 22000 && keys(v.action_map["forward_to_service"].action_forward_target_group_map) == [k]])
    error_message = "Each rule must keep its priority and forward to its own target group."
  }
}

run "an_app_without_them_gets_the_rule_it_had" {
  command = plan

  variables {
    rule_condition_map_default = {
      path_match = { path_pattern_list = ["/one/*"] }
    }
  }

  assert {
    condition     = alltrue([for v in output.data["api"].elb_listener_map : tolist(v.rule_condition_map["host_match"].host_header_pattern_list) == tolist(["api.example.com"])])
    error_message = "The rule must match the certificate's host."
  }
  assert {
    condition     = alltrue([for v in output.data["api"].elb_listener_map : tolist(v.rule_condition_map["path_match"].path_pattern_list) == tolist(["/one/*"]) && length(v.rule_condition_map["path_match"].path_regex_list) == 0 && length(v.rule_condition_map) == 2])
    error_message = "The rule must match the plain pattern alone."
  }
}

# How an app takes every path of its host
run "an_empty_host_match_is_the_certificates_host" {
  command = plan

  variables {
    rule_condition_map_default = {
      host_match = {}
    }
  }

  assert {
    condition     = alltrue([for v in output.data["api"].elb_listener_map : tolist(v.rule_condition_map["host_match"].host_header_pattern_list) == tolist(["api.example.com"]) && length(v.rule_condition_map) == 1])
    error_message = "The rule must match the certificate's host alone."
  }
  assert {
    condition     = alltrue([for v in output.data["api"].listen_target_map : length(v.rule_condition_map["host_match"]) == 0])
    error_message = "The recorded condition must stay empty."
  }
}
