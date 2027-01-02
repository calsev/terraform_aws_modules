module "name_map" {
  source                          = "../../name_map"
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_map                        = local.l0_map
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_regex_allow_list           = var.name_regex_allow_list
  name_suffix_default             = var.name_suffix_default
  std_map                         = var.std_map
}

locals {
  release_digest_input = {
    RELEASE_PUBLISHED_DIGEST = { type = "PLAINTEXT", value = "#{ImageManifestDeploy.PUBLISHED_DIGEST}" }
  }
  release_prepare_input = {
    for k, v in local.lx_map : k => {
      RELEASE_TASK_DEFINITION = {
        type  = "PLAINTEXT"
        value = v.deploy_in_manifest_stage ? "#{ImageManifestPrepareDeployRegister.PINNED_TASK_DEFINITION}" : "#{PrepareDeployRegister.PINNED_TASK_DEFINITION}"
      }
    }
  }
  release_deploy_output = {
    for k, v in local.lx_map : k => {
      RELEASE_TASK_DEFINITION = {
        type  = "PLAINTEXT"
        value = v.deploy_in_manifest_stage ? "#{ImageManifestServiceDeployCodeDeployTrigger.PINNED_TASK_DEFINITION}" : "#{ServiceDeployCodeDeployTrigger.PINNED_TASK_DEFINITION}"
      }
    }
  }
  release_tag = {
    for k, v in local.lx_map : k => "deployed-${v.image_tag_base}-${module.ecs_service.data[k].name_effective}" if v.deployment_uses_codedeploy && v.image_has_default
  }
  # The release step writes the retention tag only once CodeDeploy reports success, so its
  # build outlasts CodeDeploy's 60-minute wait for a healthy replacement task set, the
  # configured ready and termination waits, the traffic shift and the tag write's retries.
  release_build_timeout_minutes = {
    for k, v in local.lx_map : k => sum([
      5,  # Build setup, the digest checks and the registration
      60, # CodeDeploy's wait for a healthy replacement task set
      var.deployment_blue_green_timeout_action_default == "STOP_DEPLOYMENT" ? (v.blue_green_timeout_wait_minutes == null ? var.deployment_blue_green_timeout_wait_minutes_default : v.blue_green_timeout_wait_minutes) : 0,
      var.deployment_blue_green_terminate_on_success_default ? (v.blue_green_termination_wait_minutes == null ? var.deployment_blue_green_termination_wait_minutes_default : v.blue_green_termination_wait_minutes) : 0,
      15, # The all-at-once traffic shift, and up to 10 minutes of retention tag retries
    ]) if v.deployment_uses_codedeploy && v.image_has_default
  }
  release_buildspec = {
    for k, v in local.lx_map : k => yamlencode({
      version = 0.2
      env = {
        shell              = "bash"
        exported-variables = ["PINNED_TASK_DEFINITION"]
        variables = merge({
          RELEASE_SOURCE_IMAGE     = "${var.ecr_data_map[v.image_ecr_repo_key].repo_url}:${v.image_tag_base}"
          RELEASE_TASK_FAMILY      = module.ecs_task.data[k].task_definition_arn_latest
          RELEASE_RETENTION_TAG    = local.release_tag[k]
          RELEASE_APPLICATION      = module.codedeploy_app.data[k].name_effective
          RELEASE_DEPLOYMENT_GROUP = module.codedeploy_group.data[k].name_effective
          RELEASE_APP_SPEC         = jsonencode(local.create_file_app_spec_1_map[k].app_spec)
          RELEASE_CLUSTER          = local.ecs_cluster_data[k].name_effective
          RELEASE_SERVICE          = module.ecs_service.data[k].name_effective
          RELEASE_DESIRED_COUNT    = tostring(v.desired_count)
          }, v.deploy_producer == null ? {} : {
          RELEASE_PRODUCER_PIPELINE = reverse(split(":", v.deploy_producer.pipeline_arn))[0]
          RELEASE_PRODUCER_TAG      = v.deploy_producer.retention_tag
        })
      }
      phases = {
        build = {
          commands = [
            "export RELEASE_TASK_CONFIGURATION=\"$(echo '${base64gzip(jsonencode(module.ecs_task.registration[k]))}' | base64 -d | gunzip)\"",
            "echo '${base64gzip(file("${path.module}/deploy_release.py"))}' | base64 -d | gunzip > /tmp/ecs_app_deploy_release.py",
            "PINNED_TASK_DEFINITION=$(python3 /tmp/ecs_app_deploy_release.py)",
            "export PINNED_TASK_DEFINITION",
          ]
        }
      }
    }) if v.deployment_uses_codedeploy && v.image_has_default
  }
  # Inline, so the stage never depends on files in the deployed commit
  rolling_buildspec = {
    for k, v in local.lx_map : k => yamlencode({
      version = 0.2
      env = {
        shell              = "bash"
        exported-variables = ["DEPLOYMENT_ID"]
      }
      phases = {
        build = {
          commands = [
            join(" ", concat(
              [
                "DEPLOYMENT_ID=$(aws ecs update-service",
                "--cluster ${local.ecs_cluster_data[k].name_effective}",
                "--service ${module.ecs_service.data[k].name_effective}",
                "--force-new-deployment",
              ],
              # The service has no tasks until its image exists, see create_service_map
              var.service_scheduling_strategy_default == "DAEMON" ? [] : ["--desired-count ${v.desired_count}"],
              ["--query \"service.deployments[?status=='PRIMARY'] | [0].id\" --output text)"],
            )),
            "echo \"Started $DEPLOYMENT_ID\"",
            "export DEPLOYMENT_ID",
          ]
        }
      }
    }) if !v.deployment_uses_codedeploy
  }
  ci_cd_deploy_data_map = {
    for k, v in local.lx_map : k => {
      build_map = merge(
        module.code_build.data[k].build_map,
        v.image_build_enabled ? module.image_build.data[k].build_map : null,
        {
          # The deploy projects of the apps this pipeline also deploys
          for k_with in v.pipe_deploy_app_key_list : "pipe_deploy_${k_with}" => module.code_build.data[k_with].build_map["pipe_deploy"]
        },
      )
    }
  }
  create_ci_cd_build_map = {
    for k, v in local.lx_map : k => merge(v, {
      build_map = merge(
        {
          for project_key in concat(["pipe_deploy"], v.prepare_deploy_enabled ? ["pipe_prepare_deploy"] : []) : project_key => {
            build_timeout_minutes = lookup(local.release_build_timeout_minutes, k, null)
            # A build can still write the retention tag after CodePipeline abandons it.
            concurrent_build_limit      = project_key == "pipe_deploy" && v.deployment_uses_codedeploy && v.image_has_default ? 1 : null
            environment_type            = "cpu-arm-amazon-small" # This just creates a deployment, so cheap as possible
            iam_role_arn                = module.code_build_role[k].data.iam_role_arn
            input_artifact_list         = [v.build_artifact_name]
            source_build_spec           = v.deployment_uses_codedeploy ? lookup(local.release_buildspec, k, v.path_repo_root_to_deploy_spec) : local.rolling_buildspec[k]
            source_type                 = "CODEPIPELINE"
            vpc_security_group_key_list = v.vpc_security_group_key_list_instance
          }
        },
        {
          # One project per PreDeploy and PostDeploy action: pipe_pre_deploy_<key>, pipe_post_deploy_<key>
          for k_task, v_task in merge(
            { for k_pre, v_pre in v.pre_deploy_task_map : "pre_deploy_${k_pre}" => v_pre },
            { for k_post, v_post in v.post_deploy_task_map : "post_deploy_${k_post}" => v_post },
            ) : "pipe_${k_task}" => {
            build_timeout_minutes = v_task.timeout_minutes + 5 # The script stops the task at its own timeout first
            environment_type      = "cpu-arm-amazon-small"     # This only starts and watches the task
            environment_variable_map = {
              for k_var, v_var in merge({
                POST_DEPLOY_CAPACITY_PROVIDER_STRATEGY = jsonencode([{ capacityProvider = local.ecs_cluster_data[k].capacity_provider_name, weight = 1 }])
                POST_DEPLOY_CLUSTER                    = local.ecs_cluster_data[k].name_effective
                POST_DEPLOY_CONTAINER                  = v_task.container_key
                POST_DEPLOY_LOG_GROUP                  = module.ecs_task.data[k].log.log_group_name
                POST_DEPLOY_LOG_STREAM_PREFIX          = module.ecs_task.data[k].name_context
                POST_DEPLOY_NETWORK_CONFIGURATION = module.ecs_service.data[k].network_mode != "awsvpc" ? "" : jsonencode({
                  awsvpcConfiguration = {
                    assignPublicIp = module.ecs_service.data[k].assign_public_ip ? "ENABLED" : "DISABLED"
                    securityGroups = module.ecs_service.data[k].vpc_security_group_id_list
                    subnets        = module.ecs_service.data[k].vpc_subnet_id_list
                  }
                })
                POST_DEPLOY_OVERRIDES = jsonencode({ containerOverrides = [{
                  # Joined like the container's own command (ecs/task command_join): a bash -c entrypoint runs only the first element
                  command = (v.container_definition_map[v_task.container_key].command_join == null ? var.task_container_command_join_default : v.container_definition_map[v_task.container_key].command_join) ? [join(" && ", v_task.command_list)] : v_task.command_list
                  name    = v_task.container_key
                }] })
                POST_DEPLOY_STARTED_BY      = replace(k_task, "_", "-") # pre-deploy-<key> or post-deploy-<key>
                POST_DEPLOY_TASK_DEFINITION = v.deployment_uses_codedeploy ? "" : module.ecs_task.data[k].task_definition_arn_latest
                POST_DEPLOY_TIMEOUT_SECONDS = tostring(v_task.timeout_minutes * 60)
                },
                # A wait_for_old_tasks task (pre-deploy tasks have no such field)
                !lookup(v_task, "wait_for_old_tasks", false) ? {} : {
                  POST_DEPLOY_REPOSITORY_URL     = var.ecr_data_map[v.image_ecr_repo_key].repo_url
                  POST_DEPLOY_SERVICE            = module.ecs_service.data[k].name_effective
                  POST_DEPLOY_WAIT_FOR_OLD_TASKS = "true"
                  POST_DEPLOY_WAIT_SCRIPT        = local.wait_for_old_tasks_script_path
                },
              ) : k_var => { type = "PLAINTEXT", value = v_var }
            }
            iam_role_arn        = module.code_build_role[k].data.iam_role_arn
            input_artifact_list = [v.build_artifact_name]
            # Inline, so the stage never depends on files in the deployed branch
            source_build_spec = yamlencode({
              env = { shell = "bash" }
              phases = { build = { commands = concat(
                # The wait's helper, written out first (gzipped, so the buildspec stays small)
                lookup(v_task, "wait_for_old_tasks", false) ? [
                  format("echo '%s' | base64 -d | gunzip > %s",
                    base64gzip(replace(local.wait_for_old_tasks_script, "__IMAGE_BUILD_LABEL__", v_task.wait_for_old_tasks_image_label)),
                    local.wait_for_old_tasks_script_path,
                  )
                ] : [],
                [file("${path.module}/post_deploy_task.sh")],
              ) } }
              version = 0.2
            })
            source_type                 = "CODEPIPELINE"
            vpc_security_group_key_list = v.vpc_security_group_key_list_instance
          }
        },
      )
    })
  }
  create_ci_cd_image_map = {
    for k, v in local.lx_map : k => merge(v, {
      export_deploy_digest         = v.deployment_uses_codedeploy
      role_policy_attach_arn_map   = v.build_role_policy_attach_arn_map
      role_policy_create_json_map  = v.build_role_policy_create_json_map
      role_policy_inline_json_map  = v.build_role_policy_inline_json_map
      role_policy_managed_name_map = v.build_role_policy_managed_name_map
      vpc_security_group_key_list  = v.vpc_security_group_key_list_instance
    }) if v.image_build_enabled
  }
  service_stage_list_map = {
    for k, v in local.lx_map : k => concat(
      v.prepare_deploy_enabled ? [{
        name = "PrepareDeploy"
        action_map = {
          Register = {
            configuration_build_project_key = "pipe_prepare_deploy"
            input_artifact_list             = [v.build_artifact_name]
            configuration_build_environment_map = merge(v.image_build_enabled ? local.release_digest_input : {}, {
              RELEASE_PREPARE = { type = "PLAINTEXT", value = "true" }
            })
          }
        }
      }] : [],
      # Run migrations on the new image while the old tasks still serve.
      length(v.pre_deploy_task_map) == 0 ? [] : [
        {
          action_map = {
            for k_task, v_task in v.pre_deploy_task_map : v_task.action_name => {
              configuration_build_project_key     = "pipe_pre_deploy_${k_task}"
              input_artifact_list                 = [v.build_artifact_name]
              configuration_build_environment_map = v.deployment_uses_codedeploy ? local.release_prepare_input[k] : null
            }
          }
          name = "PreDeploy"
        },
      ],
      [
        {
          # Deploy this service and any companions in parallel.
          action_map = merge(
            {
              CodeDeployTrigger = {
                # The CodeDeploy integration insists on managing the task as well, so we use CodeBuild, see
                # https://docs.aws.amazon.com/codepipeline/latest/userguide/action-reference-ECSbluegreen.html#action-reference-ECSbluegreen-config
                configuration_build_project_key = "pipe_deploy"
                input_artifact_list             = [v.build_artifact_name]
                configuration_build_environment_map = v.deployment_uses_codedeploy ? merge(
                  v.image_build_enabled ? local.release_digest_input : {},
                  v.prepare_deploy_enabled ? local.release_prepare_input[k] : {},
                ) : null
              }
            },
            {
              for k_with in v.pipe_deploy_app_key_list : "CodeDeployTrigger_${k_with}" => {
                configuration_build_project_key     = "pipe_deploy_${k_with}"
                input_artifact_list                 = [local.lx_map[k_with].build_artifact_name]
                configuration_build_environment_map = local.lx_map[k_with].deployment_uses_codedeploy ? local.release_digest_input : null
              }
            },
          )
          name = "ServiceDeploy"
        },
      ],
      length(v.post_deploy_task_map) == 0 ? [] : [
        {
          action_map = {
            for k_task, v_task in v.post_deploy_task_map : v_task.action_name => {
              configuration_build_project_key     = "pipe_post_deploy_${k_task}"
              input_artifact_list                 = [v.build_artifact_name]
              configuration_build_environment_map = v.deployment_uses_codedeploy && !v_task.wait_for_old_tasks ? local.release_deploy_output[k] : null
            }
          }
          name = "PostDeploy"
        },
      ],
    ) if v.pipe_deploy_with_app_key == null
  }
  create_cicd_pipe_map = {
    for k, v in local.lx_map : k => merge(v, {
      # CodePipeline queues executions at each stage. Different stages can overlap.
      # Keep the staging tag stable until all consumers finish. The manifest stays first
      # (run_order 1) and keeps its ImageManifestDeploy variable namespace.
      deploy_stage_list = concat(
        flatten([for enabled in [v.image_build_enabled] : [
          for stage in module.image_build.data[k].build_stage_list : {
            name = stage.name
            action_map = merge(stage.action_map, [
              for i, group in local.service_stage_list_map[k] : {
                # Include the old stage name so tasks with the same key stay distinct.
                for name, action in group.action_map : "${group.name}${name}" => merge(action, { run_order = i + 2 })
              } if v.deploy_in_manifest_stage && stage.name == "ImageManifest"
            ]...)
          }
        ] if enabled]),
        [for stage in local.service_stage_list_map[k] : stage if !v.deploy_in_manifest_stage],
        flatten([for enabled in [v.image_build_enabled] : module.image_build.data[k].completion_stage_list if enabled]),
      )
      # Queues for migrations keep pending executions in order.
      execution_mode = length(v.pre_deploy_task_map) + length(v.post_deploy_task_map) == 0 ? null : "QUEUED"
    }) if v.pipe_deploy_with_app_key == null
  }
  create_ci_cd_deploy_policy_map = {
    for k, v in local.lx_map : k => merge(v, {
      ecs_cluster_name = local.ecs_cluster_data[k].name_effective
      ecs_service_name = module.ecs_service.data[k].name_effective
    }) if !v.deployment_uses_codedeploy
  }
  create_cluster_map = {
    for k, v in local.lx_map : k => merge(v, {
      vpc_security_group_key_list = v.vpc_security_group_key_list_instance
    }) if !var.use_fargate
  }
  create_deployment_map = {
    for k, v in local.lx_map : k => merge(v, {
      ecs_service_map = {
        (k) = {
          cluster_key = k
        }
      }
    }) if v.deployment_uses_codedeploy
  }
  create_fargate_map = {
    for k, v in local.lx_map : k => v if var.use_fargate
  }
  create_file_app_spec_1_map = {
    for k, v in local.lx_map : k => merge(v, {
      app_spec = {
        Resources = [
          {
            TargetService = {
              Properties = {
                CapacityProviderStrategy = [
                  {
                    Base = 0
                    CapacityProvider : local.ecs_cluster_data[k].capacity_provider_name
                    Weight = 100
                  },
                ]
                LoadBalancerInfo = {
                  # Point to initial environment and toggle externally
                  # This file is only created for blue-green deployments, those always have one ELB target, and env "${k}_${blue}" is first
                  ContainerName = module.ecs_service.data[k].elb_target_map[keys(v.listen_target_map)[0]].container_name
                  ContainerPort = module.ecs_service.data[k].elb_target_map[keys(v.listen_target_map)[0]].container_port
                }
                TaskDefinition = module.ecs_task.data[k].task_definition_arn_latest
              }
              Type = "AWS::ECS::Service"
            }
          }
        ]
        version = "0.0"
      }
    })
  }
  create_file_app_spec_x_map = {
    for k, v in local.create_file_app_spec_1_map : k => merge(v, {
      revision_spec = {
        applicationName     = module.codedeploy_app.data[k].name_effective
        deploymentGroupName = module.codedeploy_group.data[k].name_effective
        revision = {
          appSpecContent = {
            content = v.app_spec
          }
          revisionType = "AppSpecContent"
        }
      }
    }) if v.deployment_uses_codedeploy
  }
  create_file_deploy_script_map = {
    for k, v in local.create_file_app_spec_1_map : k => merge(v, {
      deploy_script = templatefile("${path.module}/deploy_script_codedeploy.sh", {
        codedeploy_application_name = module.codedeploy_app.data[k].name_effective
        deployment_group_name       = module.codedeploy_group.data[k].name_effective
        app_spec_content            = replace(jsonencode(v.app_spec), "\"", "\\\"")
        app_spec_sha256             = sha256(jsonencode(v.app_spec))
      })
    }) if v.deployment_uses_codedeploy
  }
  create_file_deploy_spec_map = {
    for k, v in local.lx_map : k => merge(v, {
      deploy_spec = templatefile("${path.module}/deploy_spec.yml", {
        path_repo_root_to_deploy_script = v.path_repo_root_to_deploy_script
      })
    }) if v.deployment_uses_codedeploy
  }
  create_image_lookup_map = {
    for k, v in local.lx_map : k => {
      # An ARN is arn:<partition>:ecr:<region>:<account>:repository/<name>
      region          = split(":", v.image_repository_arn)[3]
      registry_id     = split(":", v.image_repository_arn)[4]
      repository_name = trimprefix(split(":", v.image_repository_arn)[5], "repository/")
    } if v.image_has_default
  }
  create_service_map = {
    for k, v in local.lx_map : k => merge(v, {
      # A task cannot start before its image exists. The pipeline publishes the image, and then
      # its deploy stage sets the configured count.
      desired_count = anytrue([for v_container in values(v.container_definition_map) : v_container.image == null]) && !lookup(local.image_tag_exists_map, k, true) ? 0 : v.desired_count
    })
  }
  create_target_1_list = flatten([
    for k, v in local.lx_map : [
      for k_lt, v_lt in v.listen_target_map : merge(v, v_lt, {
        k_lt        = k_lt
        target_port = v_lt.container_port
      })
    ]
  ])
  create_target_x_map = {
    for v in local.create_target_1_list : v.k_lt => v
  }
  create_task_map = {
    for k, v in local.lx_map : k => merge(v, {
      container_definition_map = {
        for k_container, v_container in v.container_definition_map : k_container => merge(v_container, {
          image = v_container.image == null ? v.image_has_default ? "${var.ecr_data_map[v.image_ecr_repo_key].repo_url}:${v.image_tag_base}" : null : v_container.image
        })
      }
      ecs_cluster_key = k
    })
  }
  ecs_cluster_data = var.use_fargate ? module.fargate_cluster.data : module.ecs_cluster.data
  image_tag_exists_map = {
    for k, v in data.aws_ecr_images.app_image : k => anytrue([
      # A repository with no images reads as null, not as an empty list
      for image in v.image_ids == null ? [] : v.image_ids : image.image_tag == local.lx_map[k].image_tag_base
    ])
  }
  wait_for_old_tasks_script_path = "/tmp/ecs_app_wait_for_old_tasks.py"
  wait_for_old_tasks_script      = file("${path.module}/wait_for_old_tasks.py")
  l0_map = {
    for k, v in var.app_map : k => v
  }
  l1_map = {
    for k, v in local.l0_map : k => merge(v, module.name_map.data[k], {
      app_action_order_default_forward = v.app_action_order_default_forward == null ? var.app_action_order_default_forward_default : v.app_action_order_default_forward
      build_artifact_name              = v.build_artifact_name == null ? var.pipe_build_artifact_name_default : v.build_artifact_name
      desired_count                    = v.desired_count == null ? var.service_desired_count_default : v.desired_count
      elb_target_map = v.elb_target_map == null ? var.service_elb_target_map_default == null ? { blue = {
        # This includes only the initial target; blue-green deployments handle toggling the target
        acm_certificate_key          = null
        container_name               = null
        container_port               = null
        dns_alias_fqdn               = null
        elb_key                      = null
        health_check_port            = null
        health_check_protocol        = null
        listen_port                  = null
        listen_protocol              = null
        rule_condition_map           = null
        rule_priority                = null
        target_protocol              = null
        target_protocol_http_version = null
        target_type                  = null
      } } : var.service_elb_target_map_default : v.elb_target_map
      # An app deployed by another app's pipeline builds no image and runs that app's by default
      image_build_arch_list = v.pipe_deploy_with_app_key != null ? [] : v.image_build_arch_list == null ? var.build_image_build_arch_list_default : v.image_build_arch_list
      image_ecr_repo_key = v.image_ecr_repo_key != null ? v.image_ecr_repo_key : v.pipe_deploy_with_app_key == null ? var.build_image_ecr_repo_key_default : (
        var.app_map[v.pipe_deploy_with_app_key].image_ecr_repo_key == null ? var.build_image_ecr_repo_key_default : var.app_map[v.pipe_deploy_with_app_key].image_ecr_repo_key
      )
      image_tag_base = v.image_tag_base != null ? v.image_tag_base : v.pipe_deploy_with_app_key == null ? var.build_image_tag_base_default : (
        var.app_map[v.pipe_deploy_with_app_key].image_tag_base == null ? var.build_image_tag_base_default : var.app_map[v.pipe_deploy_with_app_key].image_tag_base
      )
      pipe_deploy_app_key_list         = sort([for k_with, v_with in local.l0_map : k_with if v_with.pipe_deploy_with_app_key == k])
      path_include_env                 = v.path_include_env == null ? var.app_path_include_env_default : v.path_include_env
      path_repo_root_to_spec_directory = v.path_repo_root_to_spec_directory == null ? var.app_path_repo_root_to_spec_directory_default : v.path_repo_root_to_spec_directory
      path_terraform_app_to_repo_root  = v.path_terraform_app_to_repo_root == null ? var.app_path_terraform_app_to_repo_root_default == null ? null : trim(var.app_path_terraform_app_to_repo_root_default, "/") : trim(v.path_terraform_app_to_repo_root, "/")
      post_deploy_task_map = {
        for k_task, v_task in v.post_deploy_task_map == null ? {} : v.post_deploy_task_map : k_task => merge(v_task, {
          action_name     = join("", [for word in split("_", k_task) : title(word)])
          container_key   = v_task.container_key == null ? keys(v.container_definition_map)[0] : v_task.container_key
          timeout_minutes = v_task.timeout_minutes == null ? var.post_deploy_task_timeout_minutes_default : v_task.timeout_minutes
        })
      }
      pre_deploy_task_map = {
        for k_task, v_task in v.pre_deploy_task_map == null ? {} : v.pre_deploy_task_map : k_task => merge(v_task, {
          action_name     = join("", [for word in split("_", k_task) : title(word)])
          container_key   = v_task.container_key == null ? keys(v.container_definition_map)[0] : v_task.container_key
          timeout_minutes = v_task.timeout_minutes == null ? var.post_deploy_task_timeout_minutes_default : v_task.timeout_minutes
        })
      }
    })
  }
  l2_map = {
    for k, v in local.l0_map : k => {
      auto_scaling_num_instances_max = local.l1_map[k].desired_count * 2
      deployment_controller_type     = length(local.l1_map[k].elb_target_map) == 1 ? v.deployment_controller_type == null ? var.service_deployment_controller_type_default : v.deployment_controller_type : "ECS"
      elb_target_map = {
        for k_targ, v_targ in local.l1_map[k].elb_target_map : k_targ => merge(v_targ, {
          listen_protocol = v_targ.listen_protocol == null ? var.listener_listen_protocol_default : v_targ.listen_protocol
        })
      }
      image_build_enabled        = length(local.l1_map[k].image_build_arch_list) != 0
      image_has_default          = var.ecr_data_map != null && local.l1_map[k].image_ecr_repo_key != null && local.l1_map[k].image_tag_base != null
      path_env_suffix            = local.l1_map[k].path_include_env ? "_${var.std_map.env}" : ""
      wait_for_old_tasks_enabled = anytrue([for v_task in values(local.l1_map[k].post_deploy_task_map) : v_task.wait_for_old_tasks])
    }
  }
  l3_map = {
    for k, v in local.l0_map : k => {
      deployment_uses_codedeploy          = local.l2_map[k].deployment_controller_type == "CODE_DEPLOY"
      deployment_style_use_blue_green     = local.l2_map[k].deployment_controller_type == "CODE_DEPLOY" ? v.deployment_style_use_blue_green == null ? var.deployment_style_use_blue_green_default : v.deployment_style_use_blue_green : false
      path_repo_root_to_deploy_script     = local.l2_map[k].deployment_controller_type != "CODE_DEPLOY" ? null : "${local.l1_map[k].path_repo_root_to_spec_directory}/${k}_deploy${local.l2_map[k].path_env_suffix}.sh"
      path_repo_root_to_deploy_spec       = local.l2_map[k].deployment_controller_type != "CODE_DEPLOY" ? null : "${local.l1_map[k].path_repo_root_to_spec_directory}/${k}_deploy${local.l2_map[k].path_env_suffix}.yml"
      path_terraform_app_to_deploy_script = local.l2_map[k].deployment_controller_type != "CODE_DEPLOY" ? null : "${local.l1_map[k].path_terraform_app_to_repo_root}/${local.l1_map[k].path_repo_root_to_spec_directory}/${k}_deploy${local.l2_map[k].path_env_suffix}.sh"
      path_terraform_app_to_deploy_spec   = local.l2_map[k].deployment_controller_type != "CODE_DEPLOY" ? null : "${local.l1_map[k].path_terraform_app_to_repo_root}/${local.l1_map[k].path_repo_root_to_spec_directory}/${k}_deploy${local.l2_map[k].path_env_suffix}.yml"
      # Scope image verification and retention writes to the app's repository.
      image_repository_arn = !local.l2_map[k].image_has_default ? null : format(
        "arn:%s:ecr:%s:%s:repository/%s",
        var.std_map.iam_partition,
        split(".", split("/", var.ecr_data_map[local.l1_map[k].image_ecr_repo_key].repo_url)[0])[3],
        split(".", split("/", var.ecr_data_map[local.l1_map[k].image_ecr_repo_key].repo_url)[0])[0],
        join("/", slice(split("/", var.ecr_data_map[local.l1_map[k].image_ecr_repo_key].repo_url), 1, length(split("/", var.ecr_data_map[local.l1_map[k].image_ecr_repo_key].repo_url)))),
      )
    }
  }
  l4_map = {
    for k, v in local.l0_map : k => {
      # Rolling services have separate build and deploy holds for upgrades.
      deploy_in_manifest_stage = (
        local.l3_map[k].deployment_uses_codedeploy && local.l2_map[k].image_build_enabled &&
        startswith(var.std_map.env, "st") && local.l1_map[k].image_tag_base == var.std_map.env
      )
      prepare_deploy_enabled = v.pipe_deploy_with_app_key == null && local.l3_map[k].deployment_uses_codedeploy && length(local.l1_map[k].pre_deploy_task_map) != 0
      deployment_environment_map = merge(
        # Consumed by create_deployment_map; ports are not actually used by deployments, only below when unrolling targets
        {
          blue = {
            listen_port = v.deployment_listen_port_prod == null ? var.app_deployment_listen_port_prod_default : v.deployment_listen_port_prod
          }
        },
        local.l3_map[k].deployment_style_use_blue_green ? {
          green = {
            listen_port = v.deployment_listen_port_test == null ? var.app_deployment_listen_port_test_default : v.deployment_listen_port_test
          }
        } : {}
      )
      elb_target_map = {
        # These keys must match the unrolled target keys, even if a single-keyed target uses blue-green
        for k_targ, v_targ in local.l2_map[k].elb_target_map : local.l3_map[k].deployment_style_use_blue_green ? "${k}_blue" : "${k}_${k_targ}" => v_targ
      }
    }
  }
  l5_map = {
    for k, v in local.l0_map : k => {
      listen_target_list = flatten([
        # The product of targets and deployment environments
        for k_targ, v_targ in local.l2_map[k].elb_target_map : [ # This is intentionally l2
          for k_dep, v_dep in local.l4_map[k].deployment_environment_map : merge(
            v_targ,
            v_dep,
            {
              acm_certificate_key = v_targ.acm_certificate_key == null ? var.listener_acm_certificate_key_default : v_targ.acm_certificate_key
              k_lt                = local.l3_map[k].deployment_style_use_blue_green ? "${k}_${k_dep}" : "${k}_${k_targ}"
              listen_port         = v_targ.listen_port == null ? v_dep.listen_port : v_targ.listen_port
              rule_condition_map  = v_targ.rule_condition_map == null ? var.rule_condition_map_default : v_targ.rule_condition_map
            },
          )
        ]
      ])
    }
  }
  l6_map = {
    for k, v in local.l0_map : k => {
      listen_target_map = {
        for v_lt in local.l5_map[k].listen_target_list : v_lt.k_lt => merge(v_lt, {
          action_map = merge(v.action_map == null ? var.listener_action_map_default : v.action_map, {
            forward_to_service = {
              action_order = local.l1_map[k].app_action_order_default_forward
              action_type  = "forward"
            }
          })
          rule_condition_map = merge(
            v_lt.rule_condition_map,
            # Keep the certificate's host as the default unless explicit hosts reuse the listener's certificate.
            startswith(v_lt.listen_protocol, "HTTP") && (v_lt.listen_protocol != "HTTPS" || v_lt.acm_certificate_key != null || !anytrue([
              for condition in values(v_lt.rule_condition_map) : try(length(condition.host_header_pattern_list) > 0, false)
              ])) ? {
              host_match = {}
            } : {},
            # A host_match that lists its hosts replaces it
            { for k_rule, v_rule in v_lt.rule_condition_map : k_rule => v_rule if v_rule.host_header_pattern_list != null },
          )
        })
      }
    }
  }
  lx_map = {
    for k, v in local.l0_map : k => merge(local.l1_map[k], local.l2_map[k], local.l3_map[k], local.l4_map[k], local.l5_map[k], local.l6_map[k])
  }
  output_data = {
    for k, v in local.lx_map : k => merge(
      {
        for k_attr, v_attr in v : k_attr => v_attr if !contains(["listen_target_list"], k_attr)
      },
      {
        # The label is an input to the embedded script. Preserve the exported task configuration.
        post_deploy_task_map = {
          for k_task, v_task in v.post_deploy_task_map : k_task => {
            for k_attr, v_attr in v_task : k_attr => v_attr if k_attr != "wait_for_old_tasks_image_label"
          }
        }
        ci_cd_build   = module.code_build.data[k]
        ci_cd_image   = v.image_build_enabled ? module.image_build.data[k] : null
        ci_cd_pipe    = v.pipe_deploy_with_app_key == null ? module.code_pipe.data[k] : null
        cluster       = local.ecs_cluster_data[k]
        deploy_app    = module.codedeploy_app.data[k]
        deploy_config = module.codedeploy_config.data[k]
        deploy_group  = v.deployment_uses_codedeploy ? module.codedeploy_group.data[k] : null
        elb_listener_map = {
          for k_lt, _ in v.listen_target_map : k_lt => module.elb_listener.data[k_lt]
        }
        elb_target_map = {
          for k_lt, _ in v.listen_target_map : k_lt => module.elb_target.data[k_lt]
        }
        iam = {
          policy = {
            service_deploy = v.deployment_uses_codedeploy ? null : module.service_deploy_policy.data[k]
          }
          role = {
            ci_cd_build = module.code_build_role[k].data
          }
        }
        service       = module.ecs_service.data[k]
        task          = module.ecs_task.data[k]
        retention_tag = lookup(local.release_tag, k, null)
      }
    )
  }
}
