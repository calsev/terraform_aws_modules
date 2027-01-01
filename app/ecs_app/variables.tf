variable "app_map" {
  # Failure alerts are shared. Configure resource exclusions in the monitoring stack.
  type = map(object({
    app_action_order_default_forward = optional(number)
    action_map = optional(map(object({
      action_fixed_response_content_type         = optional(string)
      action_fixed_response_message_body         = optional(string)
      action_fixed_response_status_code          = optional(number)
      action_forward_stickiness_duration_seconds = optional(number)
      action_forward_stickiness_enabled          = optional(bool)
      action_forward_target_group_map = optional(map(object({
        target_group_weight = optional(number)
      })))
      action_order                                = optional(number)
      action_redirect_host                        = optional(string)
      action_redirect_path                        = optional(string)
      action_redirect_port                        = optional(number)
      action_redirect_protocol                    = optional(string)
      action_redirect_query                       = optional(string)
      action_redirect_status_code                 = optional(string)
      action_type                                 = optional(string)
      auth_authentication_request_extra_param_map = optional(map(string))
      auth_cognito_client_app_key                 = optional(string)
      auth_cognito_pool_key                       = optional(string)
      auth_oidc_authorization_endpoint            = optional(string)
      auth_oidc_client_id                         = optional(string)
      auth_oidc_client_secret                     = optional(string)
      auth_oidc_issuer                            = optional(string)
      auth_oidc_token_endpoint                    = optional(string)
      auth_oidc_user_info_endpoint                = optional(string)
      auth_on_unauthenticated_request             = optional(string)
      auth_scope_list                             = optional(list(string))
      auth_session_cookie_name                    = optional(string)
      auth_session_timeout_seconds                = optional(number)
    })))
    auto_scaling_num_instances_max      = optional(number)
    auto_scaling_num_instances_min      = optional(number)
    auto_scaling_protect_from_scale_in  = optional(bool)
    blue_green_termination_wait_minutes = optional(number)
    blue_green_timeout_wait_minutes     = optional(number)
    build_artifact_name                 = optional(string)
    build_data_key                      = optional(string)
    build_environment_size              = optional(string) # e.g. small, medium, large
    build_role_policy_attach_arn_map    = optional(map(string))
    build_role_policy_create_json_map   = optional(map(string))
    build_role_policy_inline_json_map   = optional(map(string))
    build_role_policy_managed_name_map  = optional(map(string))
    build_stage_list = list(object({
      action_map = map(object({
        category      = optional(string)
        configuration = optional(map(string)) # If a config is provided all other config vars are ignored
        configuration_build_environment_map = optional(map(object({
          type  = string
          value = string
        })))
        configuration_build_project_key       = optional(string) # Must provide a config or project key
        configuration_deploy_application_name = optional(string) # Must provide all or none for deploy
        configuration_deploy_group_name       = optional(string)
        input_artifact_list                   = optional(list(string))
        # namespace is always StageNameActionKey
        output_artifact      = optional(string) # simply combined with list below
        output_artifact_list = optional(list(string))
        owner                = optional(string)
        provider             = optional(string)
        version              = optional(string)
      }))
      name = string
    }))
    container_definition_map = map(object({
      command_join               = optional(bool)
      command_list               = optional(list(string))
      environment_file_list      = optional(list(string))
      environment_map            = optional(map(string))
      entry_point                = optional(list(string))
      hostname                   = optional(string)
      image                      = optional(string)
      is_essential               = optional(bool)
      linux_capability_add_list  = optional(list(string))
      linux_capability_drop_list = optional(list(string))
      linux_device_map = optional(map(object({
        container_path  = optional(string)
        permission_list = optional(list(string))
      })), {})
      mount_point_map = optional(map(object({
        container_path = optional(string)
        read_only      = optional(bool)
      })))
      port_map = optional(map(object({
        host_port = optional(number) # Defaults to container port (key)
        protocol  = optional(string)
      })))
      privileged                 = optional(bool)
      read_only_root_file_system = optional(bool)
      reserved_memory_gib        = optional(number)
      reserved_num_vcpu          = optional(number)
      secret_map                 = optional(map(string))
      username                   = optional(string)
    }))
    deployment_controller_type      = optional(string)
    deployment_listen_port_prod     = optional(number)
    deployment_listen_port_test     = optional(number)
    deployment_style_use_blue_green = optional(bool)
    desired_count                   = optional(number)
    dns_alias_enabled               = optional(bool)
    dns_from_zone_key               = optional(string)
    docker_volume_map = optional(map(object({
      auto_provision_enabled = optional(bool)
      driver                 = optional(string)
      driver_option_map      = optional(map(string))
      label_map              = optional(map(string))
      scope                  = optional(string)
    })))
    ecs_exec_enabled = optional(bool)
    efs_volume_map = optional(map(object({
      authorization_access_point_id = optional(string)
      authorization_iam_enabled     = optional(bool)
      file_system_id                = optional(string)
      root_directory                = optional(string)
      transit_encryption_enabled    = optional(bool)
      transit_encryption_port       = optional(string)
    })))
    elb_health_check_grace_period_seconds = optional(number)
    elb_target_map = optional(map(object({
      acm_certificate_key   = optional(string)
      container_name        = optional(string)
      container_port        = optional(number)
      dns_alias_fqdn        = optional(string)
      elb_key               = optional(string)
      health_check_port     = optional(number)
      health_check_protocol = optional(string)
      listen_port           = optional(number) # Defaults to prod/test ports
      listen_protocol       = optional(string)
      rule_condition_map = optional(map(object({
        host_header_pattern_list = optional(list(string))
        http_header_map = optional(map(object({
          pattern_list = list(string)
        })))
        http_request_method_list = optional(list(string))
        path_pattern_list        = optional(list(string))
        path_regex_list          = optional(list(string), []) # Whole-path regular expressions
        query_string_map = optional(map(object({
          key_pattern   = optional(string)
          value_pattern = string
        })))
        source_ip_list = optional(list(string))
      })))
      rule_priority                = optional(number)
      target_protocol              = optional(string)
      target_protocol_http_version = optional(string)
      target_type                  = optional(string)
    })))
    health_check_consecutive_fail_threshold    = optional(number)
    health_check_consecutive_success_threshold = optional(number)
    health_check_enabled                       = optional(bool)
    health_check_http_path                     = optional(string)
    health_check_interval_seconds              = optional(number)
    health_check_no_response_timeout_seconds   = optional(number)
    health_check_success_code_list             = optional(list(number))
    host_volume_map = optional(map(object({
      host_path = optional(string)
    })))
    iam_instance_profile_arn                    = optional(string)
    iam_role_arn_execution                      = optional(string)
    image_build_arch_list                       = optional(list(string)) # Keep both arches unless one cannot work; see build_image_build_arch_list_default
    image_docker_context_path                   = optional(string)       # See build_image_docker_context_path_default
    image_ecr_repo_key                          = optional(string)
    image_environment_key_arch                  = optional(string)
    image_environment_key_repo_url              = optional(string)
    image_environment_key_prefix                = optional(string)
    image_environment_key_tag                   = optional(string)
    image_environment_variable_list             = optional(list(string))
    image_tag_base                              = optional(string)
    image_id                                    = optional(string) # This is for the AMI
    instance_lifetime_max_hours                 = optional(number)
    instance_refresh_protected_instance_enabled = optional(bool)
    instance_storage_gib                        = optional(number)
    instance_type                               = optional(string)
    key_pair_key                                = optional(string)
    name_append                                 = optional(string)
    name_include_app_fields                     = optional(bool)
    name_infix                                  = optional(bool)
    name_prefix                                 = optional(string)
    name_prepend                                = optional(string)
    name_suffix                                 = optional(string)
    network_mode                                = optional(string)
    path_include_env                            = optional(bool)
    path_repo_root_to_spec_directory            = optional(string)
    path_terraform_app_to_repo_root             = optional(string)
    # The app whose pipeline deploys this one, after building the image they share: this app
    # then has no pipeline or image build of its own, and runs that app's image by default
    pipe_deploy_with_app_key = optional(string)
    # A separate deploy-only pipeline consumes this producer's successful release.
    deploy_producer = optional(object({
      pipeline_arn  = string
      retention_tag = string
    }))
    # One-off tasks from this app's task definition, run in parallel after the service deploy
    # (in ImageManifest for staging versioned apps, otherwise PostDeploy); each fails the pipeline unless its container exits 0
    post_deploy_task_map = optional(map(object({
      command_list    = list(string)     # Joined with " && " like the container's command, unless its command_join is false
      container_key   = optional(string) # Defaults to the only container
      timeout_minutes = optional(number)
      # For a task that must not run beside the previous build, such as a destructive
      # migration. Only on a CodeDeploy blue/green app (one ELB target) with a single
      # container running the app's own built image. Before starting the task, the action
      # (wait_for_old_tasks.py) waits, within timeout_minutes, until every non-PRIMARY task
      # set is scaled to zero, every earlier service task is STOPPED (CodeDeploy reports
      # success before the old task set even starts to drain), and all live PRIMARY tasks
      # run the pinned app image from the same PRIMARY revision. The task runs that revision.
      # If the wait cannot verify it by the deadline, the action fails before launch.
      # So the container gets ECS_APP_APPROVED_IMAGE_DIGEST, ECS_APP_APPROVED_IMAGE_BUILD_IDS
      # (comma-separated image label values of the digest's runnable platform
      # manifests; the image must set that label), ECS_APP_CLUSTER, ECS_APP_SERVICE and
      # ECS_APP_CONTAINER, and the command must check its own image against them before
      # doing any work (for example, by reading the build ID from a file baked into the image).
      # Overlapping runs (a newer execution, a retry, an abandoned action) are the
      # command's to serialize. Retry a failed task with retry-stage-execution
      # --stage-name <stage> --retry-mode FAILED_ACTIONS to use the verified serving
      # revision. Use ImageManifest for grouped staging deployments and PostDeploy elsewhere.
      # If CodePipeline disallows the retry, run a full deploy.
      wait_for_old_tasks             = optional(bool, false)
      wait_for_old_tasks_image_label = optional(string)
    })))
    # As post_deploy_task_map, but after manifest publication and before the
    # service deploy: the task runs the new image while the old tasks still serve (database
    # migrations), and a failure stops the pipeline before the service deploys
    pre_deploy_task_map = optional(map(object({
      command_list    = list(string)
      container_key   = optional(string)
      timeout_minutes = optional(number)
    })))
    provider_instance_warmup_period_s       = optional(number)
    provider_managed_termination_protection = optional(bool)
    provider_step_size_max                  = optional(number)
    resource_memory_gib                     = optional(number)
    resource_num_vcpu                       = optional(string)
    role_policy_attach_arn_map              = optional(map(string))
    role_policy_create_json_map             = optional(map(string))
    role_policy_inline_json_map             = optional(map(string))
    role_policy_managed_name_map            = optional(map(string))
    role_path                               = optional(string)
    sticky_cookie_enabled                   = optional(bool)
    source_branch                           = optional(string)
    source_build_spec_image                 = optional(string)
    source_build_spec_manifest              = optional(string)
    source_code_star_connection_key         = optional(string)
    source_detect_changes                   = optional(bool)
    source_repository_id                    = optional(string)
    trigger_map = optional(map(object({
      event_list    = optional(list(string))
      sns_topic_arn = optional(string)
    })))
    user_data_command_list               = optional(list(string))
    vpc_az_key_list                      = optional(list(string))
    vpc_key                              = optional(string)
    vpc_security_group_key_list          = optional(list(string))
    vpc_segment_key                      = optional(string)
    vpc_security_group_key_list_instance = optional(list(string))
  }))
  validation {
    condition = alltrue([
      for k, v in var.app_map : v.pipe_deploy_with_app_key == null ? true : (
        v.pipe_deploy_with_app_key != k &&
        contains(keys(var.app_map), v.pipe_deploy_with_app_key) &&
        try(var.app_map[v.pipe_deploy_with_app_key].pipe_deploy_with_app_key == null, false)
      )
    ])
    error_message = "pipe_deploy_with_app_key must name another app in app_map that has its own pipeline (no self-references or chains)"
  }
  validation {
    condition = alltrue(flatten([
      for k, v in var.app_map : [
        for k_task, v_task in merge(
          { for k_pre, v_pre in v.pre_deploy_task_map == null ? {} : v.pre_deploy_task_map : "pre_deploy_${k_pre}" => v_pre },
          { for k_post, v_post in v.post_deploy_task_map == null ? {} : v.post_deploy_task_map : "post_deploy_${k_post}" => v_post },
          ) : v.pipe_deploy_with_app_key == null && (
          v_task.container_key == null ? length(v.container_definition_map) == 1 : contains(keys(v.container_definition_map), v_task.container_key)
        )
      ]
    ]))
    error_message = "pre_deploy_task_map and post_deploy_task_map need an app with its own pipeline, and a container_key from container_definition_map unless the app has exactly one container"
  }
  validation {
    condition = alltrue(flatten([
      for app in values(var.app_map) : [
        for task in values(app.post_deploy_task_map == null ? {} : app.post_deploy_task_map) :
        # Substituted verbatim into the helper's Python source, so only label-key characters
        !task.wait_for_old_tasks || can(regex("^[A-Za-z0-9][A-Za-z0-9._-]*$", task.wait_for_old_tasks_image_label))
      ]
    ]))
    error_message = "A task with wait_for_old_tasks must set wait_for_old_tasks_image_label to an image label key (letters, digits, '.', '_' and '-')."
  }
}

variable "app_action_order_default_forward_default" {
  type    = number
  default = 40000
}

variable "app_deployment_listen_port_prod_default" {
  type    = number
  default = 443
}

variable "app_deployment_listen_port_test_default" {
  type    = number
  default = 8443
}

variable "app_path_include_env_default" {
  type    = bool
  default = true
}

variable "app_path_repo_root_to_spec_directory_default" {
  type    = string
  default = null
}

variable "app_path_terraform_app_to_repo_root_default" {
  type    = string
  default = null
}

variable "build_environment_size_default" {
  type    = string
  default = "small"
  validation {
    condition     = contains(["small", "medium", "large", "xlarge", "2xlarge"], var.build_environment_size_default)
    error_message = "Invalid environment size"
  }
}

variable "build_environment_variable_map_default" {
  type = map(object({
    type  = string
    value = string
  }))
  default = {}
}

variable "build_image_build_arch_list_default" {
  type = list(string)
  default = [
    "amd",
    "arm",
  ]
  description = "Build both arches by default. ECS mostly runs arm (Graviton) while local and CI builds mostly run amd, so building both catches arch-specific bugs before a deploy and keeps layer caches warm on both. Pin one arch only for an image that cannot be built or run on the other, such as a GPU/CUDA image or an amd-only upstream base, and comment why at the pin."
  validation {
    condition     = length(setsubtract(toset(var.build_image_build_arch_list_default), toset(["amd", "arm"]))) == 0
    error_message = "Invalid architectures"
  }
}

variable "build_image_docker_context_path_default" {
  type        = string
  default     = null
  description = "The directory, relative to the root of the repo, that holds the Dockerfile and its build context. If set, the pipeline builds and publishes the image with the module's own build specs, and every build spec input is ignored. If null, the repo must provide the specs."
}

variable "build_image_ecr_repo_key_default" {
  type    = string
  default = null
}

variable "build_image_environment_key_arch_default" {
  type        = string
  default     = "ARCH"
  description = "Prepended by image_environment_key_prefix"
}

variable "build_image_environment_key_repo_url_default" {
  type        = string
  default     = "REPO_URL"
  description = "Prepended by image_environment_key_prefix"
}

variable "build_image_environment_key_prefix_default" {
  type        = string
  default     = ""
  description = "Prepended to all other environment keys"
}

variable "build_image_environment_key_tag_default" {
  type        = string
  default     = "TAG"
  description = "Prepended by image_environment_key_prefix"
}

variable "build_image_environment_variable_list_default" {
  type        = list(string)
  default     = []
  description = "Environment to be passed through from pipeline variables - variable.EXAMPLE will be mapped to the environment as EXAMPLE."
}

variable "build_image_tag_base_default" {
  type        = string
  default     = "latest"
  description = "The tag of the final manifest. Each arch-specific image tag will have the arch appended"
}

variable "build_role_policy_attach_arn_map_default" {
  type        = map(string)
  default     = {}
  description = "The special sauce for the role; log write and artifact read/write come free"
}

variable "build_role_policy_create_json_map_default" {
  type    = map(string)
  default = {}
}

variable "build_role_policy_inline_json_map_default" {
  type    = map(string)
  default = {}
}

variable "build_role_policy_managed_name_map_default" {
  type        = map(string)
  default     = {}
  description = "The short identifier of the managed policy, the part after 'arn:<iam_partition>:iam::aws:policy/'"
}

variable "build_source_build_spec_image_default" {
  type    = string
  default = null
}

variable "build_source_build_spec_manifest_default" {
  type    = string
  default = null
}

variable "build_vpc_access_default" {
  type    = bool
  default = true
}

variable "ci_cd_account_data" {
  type = object({
    bucket = object({
      name_effective = string
      policy = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
      })
    })
    code_star = object({
      connection = map(object({
        connection_arn = string
        policy_map = map(object({
          iam_policy_arn = string
        }))
      }))
    })
    log = object({
      log_group_name = string
      policy_map = map(object({
        iam_policy_arn = string
      }))
    })
    log_public = optional(object({ # Must be provided if any of the projects allow public access
      policy_map = map(object({
        iam_policy_arn = string
      }))
      log_group_name = string
    }))
    policy = object({
      vpc_net = object({
        iam_policy_arn = string
      })
    })
    role = object({
      build = object({
        basic = object({
          iam_role_arn = string
        })
      })
      deploy = object({
        ecs = object({
          iam_role_arn = string
        })
      })
    })
  })
}

variable "ci_cd_build_data_map" {
  type = map(object({
    build_map = map(object({
      name_effective = string
    }))
  }))
}

variable "cognito_data_map" {
  type = map(object({
    identity_pool_id = optional(string)
    user_pool_arn    = string
    user_pool_client = object({
      client_app_map = map(object({
        client_app_id = string
      }))
    })
    user_pool_endpoint = string
    user_pool_fqdn     = string
  }))
  default     = {}
  description = "Must be provided if any action uses a Cognito authorizer"
}

variable "compute_auto_scaling_iam_role_arn_service_linked_default" {
  type    = string
  default = null
}

variable "compute_auto_scaling_num_instances_max_default" {
  type    = number
  default = 1
}

variable "compute_auto_scaling_num_instances_min_default" {
  type    = number
  default = 0
}

variable "compute_auto_scaling_protect_from_scale_in_default" {
  type        = bool
  default     = null
  description = "Prevents instance cycling but required for ECS delegation. Sticks to instances once created. Defaults to provider_managed_termination_protection."
}

variable "compute_elb_target_group_key_list_default" {
  type    = list(string)
  default = []
}

variable "compute_execute_command_log_encryption_enabled_default" {
  type    = bool
  default = true
}

variable "compute_execute_command_log_retention_days_default" {
  type    = number
  default = 7
}

variable "compute_health_check_type_default" {
  type        = string
  default     = "ELB"
  description = "Defaults to EC2 if no target is attached, otherwise ELB. Must be set to ELB manually for any service attached to an ELB."
  validation {
    condition     = var.compute_health_check_type_default == null ? true : contains(["EC2", "ELB"], var.compute_health_check_type_default)
    error_message = "Invalid health check type"
  }
}

variable "compute_iam_instance_profile_arn_default" {
  type        = string
  default     = null
  description = "Defaults to role from iam_data"
}

variable "compute_image_id_default" {
  type    = string
  default = null
}

variable "compute_instance_allocation_type_default" {
  type    = string
  default = "EC2"
  validation {
    condition     = contains(["EC2", "SPOT"], var.compute_instance_allocation_type_default)
    error_message = "Invalid allocation type"
  }
}

variable "compute_instance_lifetime_max_hours_default" {
  type        = number
  default     = 0
  description = "Set nonzero to enable automatic cycling"
}

variable "compute_instance_refresh_protected_instance_enabled_default" {
  type        = bool
  default     = true
  description = "Allows autonomous auto scale-in actions such as instance rotation."
}

variable "compute_instance_storage_gib_default" {
  type        = number
  default     = 30
  description = "This is the minimum allowed"
}

variable "compute_instance_type_default" {
  type    = string
  default = "t4g.nano"
}

variable "compute_key_pair_key_default" {
  type    = string
  default = null
}

variable "compute_log_retention_days_default" {
  type    = number
  default = 7
}

variable "compute_provider_instance_warmup_period_s_default" {
  type        = number
  default     = 300
  description = "Ignored for Fargate capacity type"
}

variable "compute_provider_managed_scaling_enabled_default" {
  type        = bool
  default     = true
  description = "Ignored for Fargate capacity type"
}

variable "compute_provider_managed_termination_protection_default" {
  type        = bool
  default     = null
  description = "Delegates termination to ECS, preventing scale in for rotation. Defaults to true if instance_lifetime_max_hours is zero. Ignored for Fargate capacity type."
}

variable "compute_provider_step_size_max_default" {
  type        = number
  default     = 1
  description = "Ignored for Fargate capacity type"
}

variable "compute_provider_step_size_min_default" {
  type        = number
  default     = 1
  description = "Ignored for Fargate capacity type"
}

variable "compute_provider_target_capacity_default" {
  type        = number
  default     = 100
  description = "Ignored for Fargate capacity type"
}

variable "compute_user_data_command_list_default" {
  type    = list(string)
  default = null
}

variable "deployment_style_use_blue_green_default" {
  type        = bool
  default     = true
  description = "If true a target group and load balancer must be provided. Ignored if a custom elb_target_map is provided with more than one target or deployment controller is not CODE_DEPLOY: https://docs.aws.amazon.com/AmazonECS/latest/developerguide/register-multiple-targetgroups.html"
}

variable "deployment_auto_rollback_enabled_default" {
  type    = string
  default = true
}

variable "deployment_auto_rollback_event_list_default" {
  type    = list(string)
  default = ["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM", "DEPLOYMENT_STOP_ON_REQUEST"]
  validation {
    condition     = length(setsubtract(toset(var.deployment_auto_rollback_event_list_default), toset(["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM", "DEPLOYMENT_STOP_ON_REQUEST"]))) == 0
    error_message = "Invalid event list"
  }
}

variable "deployment_blue_green_terminate_on_success_default" {
  type    = bool
  default = true
}

variable "deployment_blue_green_termination_wait_minutes_default" {
  type        = number
  default     = 0
  description = "Ignored unless terminate_on_success is true. No other deployment can commence during this wait."
}

variable "deployment_blue_green_timeout_action_default" {
  type        = string
  default     = "CONTINUE_DEPLOYMENT"
  description = "Set to STOP_DEPLOYMENT if something will `aws deploy continue-deployment` else CONTINUE_DEPLOYMENT"
  validation {
    condition     = contains(["CONTINUE_DEPLOYMENT", "STOP_DEPLOYMENT"], var.deployment_blue_green_timeout_action_default)
    error_message = "Invalid action"
  }
}

variable "deployment_blue_green_timeout_wait_minutes_default" {
  type        = number
  default     = 5
  description = "Ignored unless timeout action is STOP_DEPLOYMENT"
}

variable "deployment_app_key_default" {
  type        = string
  default     = null
  description = "Defaults to group key"
}

variable "deployment_config_key_default" {
  type        = string
  default     = null
  description = "Defaults to group key"
}

variable "deployment_style_use_load_balancer_default" {
  type        = bool
  default     = true
  description = "If true a target group and load balancer must be provided"
}

variable "deployment_environment_map_default" {
  type = object({
    blue = object({
      elb_listener_key     = optional(string) # Defaults to key_blue
      elb_target_group_key = optional(string) # Defaults to key_blue
    })
    green = optional(object({                 # If this is included, the depoyment will use blue-green
      elb_listener_key     = optional(string) # Defaults to key_green
      elb_target_group_key = optional(string) # Defaults to key_green
    }))
  })
  default = {
    blue  = {}
    green = {}
  }
}

variable "deployment_ecs_service_cluster_key_default" {
  type    = string
  default = null
}

variable "deployment_trigger_map_default" {
  type = map(object({
    event_list    = optional(list(string))
    sns_topic_arn = optional(string)
  }))
  default = {}
}

variable "deployment_trigger_event_list_default" {
  type    = list(string)
  default = ["DEPLOYMENT_FAILURE"]
  validation {
    condition     = length(setsubtract(toset(var.deployment_trigger_event_list_default), toset(["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM", "DEPLOYMENT_STOP_ON_REQUEST"]))) == 0
    error_message = "Invalid event list"
  }
}

variable "deployment_trigger_sns_topic_arn_default" {
  type    = string
  default = null
}

variable "deployment_update_new_instances_default" {
  type    = bool
  default = true
}

variable "dns_data" {
  type = object({
    domain_to_dns_zone_map = map(object({
      dns_zone_id = string
    }))
    domain_to_sd_zone_map = map(object({
      namespace_id = string
    }))
    region_domain_cert_map = map(map(object({
      certificate_arn = string
      name_simple     = string
    })))
  })
}

variable "ecr_data_map" {
  type = map(object({
    policy_map = map(object({
      iam_policy_arn = string
    }))
    repo_url = string
  }))
  default     = null
  description = "Must be provided if any app enables image build"
}

variable "elb_data_map" {
  type = map(object({
    elb_arn            = string
    elb_dns_name       = string
    elb_dns_zone_id    = string
    load_balancer_type = string
    port_to_protocol_to_listener_map = map(map(object({
      elb_listener_arn = string
    })))
  }))
}

variable "iam_data" {
  type = object({
    iam_instance_profile_arn_ecs        = string
    iam_policy_arn_batch_submit_job     = string
    iam_policy_arn_ec2_associate_eip    = string
    iam_policy_arn_ec2_modify_attribute = string
    iam_policy_arn_ecr_get_token        = string
    iam_policy_arn_ecs_exec_ssm         = string
    iam_policy_arn_ecs_start_task       = string
    iam_policy_arn_ecs_task_execution   = string
    iam_policy_arn_lambda_vpc           = string
    iam_role_arn_backup_create          = string
    iam_role_arn_batch_service          = string
    iam_role_arn_batch_spot_fleet       = string
    iam_role_arn_ecs_task_execution     = string
    iam_role_arn_rds_monitor            = string
    key_pair_map = map(object({
      key_pair_name = string
    }))
  })
}

variable "listener_acm_certificate_key_default" {
  type        = string
  default     = null
  description = "Must be provided if a listener uses HTTPS. Ignored for other protocols."
}

variable "listener_action_map_default" {
  type = map(object({
    action_fixed_response_content_type         = optional(string)
    action_fixed_response_message_body         = optional(string)
    action_fixed_response_status_code          = optional(number)
    action_forward_stickiness_duration_seconds = optional(number)
    action_forward_stickiness_enabled          = optional(bool)
    action_forward_target_group_map = optional(map(object({
      target_group_weight = optional(number)
    })))
    action_order                                = optional(number)
    action_redirect_host                        = optional(string)
    action_redirect_path                        = optional(string)
    action_redirect_port                        = optional(number)
    action_redirect_protocol                    = optional(string)
    action_redirect_query                       = optional(string)
    action_redirect_status_code                 = optional(string)
    action_type                                 = optional(string)
    auth_authentication_request_extra_param_map = optional(map(string))
    auth_cognito_client_app_key                 = optional(string)
    auth_cognito_pool_key                       = optional(string)
    auth_oidc_authorization_endpoint            = optional(string)
    auth_oidc_client_id                         = optional(string)
    auth_oidc_client_secret                     = optional(string)
    auth_oidc_issuer                            = optional(string)
    auth_oidc_token_endpoint                    = optional(string)
    auth_oidc_user_info_endpoint                = optional(string)
    auth_on_unauthenticated_request             = optional(string)
    auth_scope_list                             = optional(list(string))
    auth_session_cookie_name                    = optional(string)
    auth_session_timeout_seconds                = optional(number)
  }))
  default     = {}
  description = "This will be merged with a default forward rule at priority app_action_order_default_forward"
}

variable "listener_action_fixed_response_content_type_default" {
  type    = string
  default = "application/json"
  validation {
    condition     = contains(["application/javascript", "application/json", "text/css", "text/html", "text/plain"], var.listener_action_fixed_response_content_type_default)
    error_message = "Invalid action_fixed_response_content_type"
  }
}

variable "listener_action_fixed_response_message_body_default" {
  type    = string
  default = null
}

variable "listener_action_fixed_response_status_code_default" {
  type    = number
  default = 200
  validation {
    condition     = var.listener_action_fixed_response_status_code_default >= 200 && var.listener_action_fixed_response_status_code_default <= 599
    error_message = "Invalid status code"
  }
}

variable "listener_action_forward_stickiness_duration_seconds_default" {
  type    = number
  default = 60 * 60
  validation {
    condition     = var.listener_action_forward_stickiness_duration_seconds_default >= 1 && var.listener_action_forward_stickiness_duration_seconds_default <= 60 * 60 * 24 * 7
    error_message = "Invalid stickiness duration"
  }
}

variable "listener_action_forward_stickiness_enabled_default" {
  type    = bool
  default = false
}

variable "listener_action_forward_target_group_map_default" {
  type = map(object({
    target_group_weight = optional(number)
  }))
  default     = null
  description = "A map of target group key to configuration. When action type is forward, defaults to key for the listener and default weight. Defaults to empty map otherwise."
}

variable "listener_action_forward_target_group_weight_default" {
  type        = number
  default     = 1
  description = "Ignored for network load balancers"
}

variable "listener_action_order_default" {
  type    = number
  default = 10000
  validation {
    condition     = var.listener_action_order_default >= 1 && var.listener_action_order_default <= 50000
    error_message = "Invalid action order"
  }
}

variable "listener_action_redirect_host_default" {
  type    = string
  default = "#{host}"
}

variable "listener_action_redirect_path_default" {
  type    = string
  default = "/#{path}"
}

variable "listener_action_redirect_port_default" {
  type        = number
  default     = null
  description = "Defaults to #{port}"
}

variable "listener_action_redirect_protocol_default" {
  type    = string
  default = "#{protocol}"
  validation {
    condition     = contains(["HTTP", "HTTPS", "#{protocol}"], var.listener_action_redirect_protocol_default)
    error_message = "Invalid action_redirect_protocol"
  }
}

variable "listener_action_redirect_query_default" {
  type    = string
  default = "#{query}"
}

variable "listener_action_redirect_status_code_default" {
  type    = string
  default = "HTTP_301"
  validation {
    condition     = contains(["HTTP_301", "HTTP_302"], var.listener_action_redirect_status_code_default)
    error_message = "Invalid action_redirect_status_code"
  }
}

variable "listener_action_type_default" {
  type    = string
  default = null
  validation {
    condition     = var.listener_action_type_default == null ? true : contains(["authenticate-cognito", "authenticate-oidc", "fixed-response", "forward", "redirect"], var.listener_action_type_default)
    error_message = "Invalid action_type"
  }
}

variable "listener_alpn_policy_default" {
  type        = string
  default     = "HTTP2Preferred"
  description = "Ignored unless protocol is TLS"
  validation {
    condition     = contains(["HTTP1Only", "HTTP2Only", "HTTP2Optional", "HTTP2Preferred"], var.listener_alpn_policy_default)
    error_message = "Invalid alpn policy"
  }
}

variable "listener_auth_authentication_request_extra_param_map_default" {
  type        = map(string)
  default     = {}
  description = "Ignored unless action_type is authenticate"
}

variable "listener_auth_cognito_client_app_key_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-cognito"
}

variable "listener_auth_cognito_pool_key_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-cognito"
}

variable "listener_auth_oidc_authorization_endpoint_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-oidc"
}

variable "listener_auth_oidc_client_id_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-oidc"
}

variable "listener_auth_oidc_client_secret_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-oidc"
}

variable "listener_auth_oidc_issuer_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-oidc"
}

variable "listener_auth_oidc_token_endpoint_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-oidc"
}

variable "listener_auth_oidc_user_info_endpoint_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate-oidc"
}

variable "listener_auth_on_unauthenticated_request_default" {
  type        = string
  default     = "deny"
  description = "Ignored unless action_type is authenticate. Authenticate involves a 302 redirect."
  validation {
    condition     = var.listener_auth_on_unauthenticated_request_default == null ? true : contains(["allow", "authenticate", "deny"], var.listener_auth_on_unauthenticated_request_default)
    error_message = "Invalid auth_on_unauthenticated_request"
  }
}

variable "listener_auth_scope_list_default" {
  type        = list(string)
  default     = ["email", "openid"]
  description = "Ignored unless action_type is authenticate"
}

variable "listener_auth_session_cookie_name_default" {
  type        = string
  default     = null
  description = "Ignored unless action_type is authenticate"
}

variable "listener_auth_session_timeout_seconds_default" {
  type        = number
  default     = 60 * 60 * 24
  description = "Ignored unless action_type is authenticate"
}

variable "listener_dns_alias_enabled_default" {
  type    = bool
  default = true
}

variable "listener_dns_from_zone_key_default" {
  type    = string
  default = null
}

variable "listener_elb_key_default" {
  type    = string
  default = null
}

variable "listener_listen_port_default" {
  type    = number
  default = 443
}

variable "listener_listen_protocol_default" {
  type    = string
  default = "HTTPS"
  validation {
    condition = contains([
      "HTTP", "HTTPS",               # ALB
      "TCP", "TCP_UDP", "TLS", "UDP" # NLB
    ], var.listener_listen_protocol_default)
    error_message = "Invalid protocol"
  }
}

variable "listener_listen_ssl_policy_default" {
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"
  description = "Ignored unless protocol is HTTPS. See https://docs.aws.amazon.com/elasticloadbalancing/latest/application/create-https-listener.html."
}

variable "listener_mutual_authentication_ignore_client_certificate_expiry_default" {
  type    = bool
  default = false
}

variable "listener_mutual_authentication_mode_default" {
  type    = string
  default = null
  validation {
    condition     = var.listener_mutual_authentication_mode_default == null ? true : contains(["off", "passthrough", "verify"], var.listener_mutual_authentication_mode_default)
    error_message = "Invalid mutual_authentication_mode"
  }
}

variable "listener_mutual_authentication_trust_store_arn_default" {
  type    = string
  default = null
}

variable "log_group_class_default" {
  type    = string
  default = "STANDARD"
  validation {
    condition     = contains(["INFREQUENT_ACCESS", "STANDARD"], var.log_group_class_default)
    error_message = "Invalid log group class"
  }
}

variable "log_kms_key_id_default" {
  type    = string
  default = null
}

variable "log_retention_days_default" {
  type    = number
  default = 14
  validation {
    condition     = contains([0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.log_retention_days_default)
    error_message = "Log retention must be one of a set of allowed values"
  }
}

variable "monitor_data" {
  type = object({
    alert = object({
      topic_map = map(object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        topic_arn = string
      }))
    })
    ecs_ssm_param_map = object({
      cpu = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        name_effective = string
      })
      gpu = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        name_effective = string
      })
    })
    # The monitoring stack's shared failure alert rules by family, absent until it applies them
    failure_alert = optional(map(object({
      event_rule_arn   = string
      event_target_arn = string
    })))
  })
}

variable "name_append_default" {
  type        = string
  default     = ""
  description = "Appended after key"
}

variable "name_include_app_fields_default" {
  type        = bool
  default     = true
  description = "If true, standard project context will be prefixed to the name. Ignored if not name_infix."
}

variable "name_infix_default" {
  type        = bool
  default     = true
  description = "If true, standard project prefix and resource suffix will be added to the name"
}

variable "name_prefix_default" {
  type        = string
  default     = ""
  description = "Prepended before context prefix"
}

variable "name_prepend_default" {
  type        = string
  default     = ""
  description = "Prepended before key"
}

# tflint-ignore: terraform_unused_declarations
variable "name_regex_allow_list" {
  type        = list(string)
  default     = []
  description = "By default, all punctuation is replaced by -"
}

variable "name_suffix_default" {
  type        = string
  default     = ""
  description = "Appended after context suffix"
}

variable "pipe_build_artifact_name_default" {
  type        = string
  default     = "SourceArtifact"
  description = "The name of the input artifact of each deploy action. Defaults to the source of the pipeline."
}

variable "pipe_build_data_key_default" {
  type        = string
  default     = null
  description = "Defaults to map key"
}

variable "pipe_iam_role_arn_default" {
  type    = string
  default = null
}

variable "pipe_pipeline_type_default" {
  type    = string
  default = "V2"
}

variable "pipe_source_artifact_encryption_key_default" {
  type    = string
  default = "alias/aws/s3"
}

variable "pipe_source_artifact_format_default" {
  type    = string
  default = "CODE_ZIP"
  validation {
    condition     = contains(["CODEBUILD_CLONE_REF", "CODE_ZIP"], var.pipe_source_artifact_format_default)
    error_message = "Invalid artifact format"
  }
}

variable "pipe_source_branch_default" {
  type    = string
  default = "main"
}

variable "pipe_source_code_star_connection_key_default" {
  type    = string
  default = null
}

variable "pipe_source_detect_changes_default" {
  type    = bool
  default = true
}

variable "pipe_source_repository_id_default" {
  type    = string
  default = null
}

variable "pipe_stage_category_default" {
  type    = string
  default = "Build"
}

variable "pipe_stage_iam_role_arn_default" {
  type    = string
  default = null
}

variable "pipe_stage_input_artifact_list_default" {
  type    = list(string)
  default = ["SourceArtifact"]
}

variable "pipe_stage_owner_default" {
  type    = string
  default = "AWS"
}

variable "pipe_stage_provider_default" {
  type    = string
  default = "CodeBuild"
}

variable "pipe_stage_version_default" {
  type    = string
  default = "1"
}

variable "pipe_trigger_pull_request_event_list_default" {
  type    = list(string)
  default = []
  validation {
    condition     = length(setsubtract(toset(var.pipe_trigger_pull_request_event_list_default), toset(["CLOSED", "OPEN", "UPDATED"]))) == 0
    error_message = "Invalid event list"
  }
}

variable "pipe_trigger_push_file_path_exclude_list_default" {
  type        = list(string)
  default     = null
  description = "Glob patterns: a push whose changed files all match one starts no pipeline (among the first 100 files that CodePipeline checks). If null, none is left out."
  validation {
    condition     = var.pipe_trigger_push_file_path_exclude_list_default == null ? true : length(var.pipe_trigger_push_file_path_exclude_list_default) >= 1 && length(var.pipe_trigger_push_file_path_exclude_list_default) <= 8
    error_message = "CodePipeline allows 1 to 8 file path patterns"
  }
}

variable "pipe_trigger_push_file_path_list_default" {
  type        = list(string)
  default     = null
  description = "Glob patterns: a push starts the pipeline only if it changes a matching file, among the first 100 that CodePipeline checks. If null, every push does."
  validation {
    condition     = var.pipe_trigger_push_file_path_list_default == null ? true : length(var.pipe_trigger_push_file_path_list_default) >= 1 && length(var.pipe_trigger_push_file_path_list_default) <= 8
    error_message = "CodePipeline allows 1 to 8 file path patterns"
  }
}

variable "pipe_variable_map_default" {
  type        = map(string)
  default     = {}
  description = "A mapping of variable name to variable value"
}

variable "pipe_webhook_enabled_default" {
  type    = bool
  default = true
}

variable "pipe_webhook_event_list_default" {
  type        = list(string)
  default     = ["push"]
  description = "See https://docs.github.com/en/webhooks/webhook-events-and-payloads#push"
}

variable "pipe_webhook_filter_map_default" {
  type = map(object({
    json_path    = string
    match_equals = string
  }))
  default     = {}
  description = "This will be merged over the filter for branch at source_branch"
}

variable "pipe_webhook_secret_is_param_default" {
  type        = bool
  default     = false
  description = "If true, an SSM param will be created, otherwise a SM secret"
}

variable "post_deploy_task_timeout_minutes_default" {
  type        = number
  default     = 15
  description = "How long a pre- or post-deploy task may take, including waiting for capacity, before it is stopped and fails the pipeline"
}

variable "role_policy_attach_arn_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_create_json_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_inline_json_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_managed_name_map_default" {
  type        = map(string)
  default     = {}
  description = "The short identifier of the managed policy, the part after 'arn:<iam_partition>:iam::aws:policy/'"
}

variable "role_path_default" {
  type    = string
  default = null
}

variable "rule_condition_map_default" {
  type = map(object({
    host_header_pattern_list = optional(list(string))
    http_header_map = optional(map(object({
      pattern_list = list(string)
    })))
    http_request_method_list = optional(list(string))
    path_pattern_list        = optional(list(string))
    path_regex_list          = optional(list(string), []) # Whole-path regular expressions
    query_string_map = optional(map(object({
      key_pattern   = optional(string)
      value_pattern = string
    })))
    source_ip_list = optional(list(string))
  }))
  default     = {}
  description = "Map of condition name to condition. All conditions must match. The default ecs_app host_match uses the certificate hostname. Set host_header_pattern_list on host_match to specify hosts. An HTTPS rule with no certificate key and a nonempty host_header_pattern_list in any condition skips the default host_match and uses a certificate already on the listener."
}

variable "rule_host_header_pattern_list_default" {
  type        = list(string)
  default     = null
  description = "Defaults to fqdn for cert if no other condition is specified. Set to [] to disable."
}

variable "rule_http_header_map_default" {
  type = map(object({
    pattern_list = list(string)
  }))
  default     = {}
  description = "A map of header name to value matchers"
}

variable "rule_http_request_method_list_default" {
  type    = list(string)
  default = []
}

variable "rule_path_pattern_list_default" {
  type    = list(string)
  default = []
}

variable "rule_priority_default" {
  type        = number
  default     = null
  description = "defaults to order in the list"
  validation {
    condition     = var.rule_priority_default == null ? true : var.rule_priority_default >= 1 && var.rule_priority_default <= 50000
    error_message = "Invalid action order"
  }
}

variable "rule_query_string_map_default" {
  type = map(object({
    key_pattern   = optional(string)
    value_pattern = string
  }))
  default = {}
}

variable "rule_source_ip_list_default" {
  type    = list(string)
  default = []
}

variable "rule_listener_key_default" {
  type        = string
  default     = null
  description = "Defaults to protocol. Has no effect if no condition is set."
}

variable "service_elb_target_map_default" {
  type = map(object({
    acm_certificate_key   = optional(string)
    container_name        = optional(string)
    container_port        = optional(number)
    dns_alias_fqdn        = optional(string)
    elb_key               = optional(string)
    health_check_port     = optional(number)
    health_check_protocol = optional(string)
    listen_port           = optional(number) # Defaults to prod/test ports
    listen_protocol       = optional(string)
    rule_condition_map = optional(map(object({
      host_header_pattern_list = optional(list(string))
      http_header_map = optional(map(object({
        pattern_list = list(string)
      })))
      http_request_method_list = optional(list(string))
      path_pattern_list        = optional(list(string))
      path_regex_list          = optional(list(string), []) # Whole-path regular expressions
      query_string_map = optional(map(object({
        key_pattern   = optional(string)
        value_pattern = string
      })))
      source_ip_list = optional(list(string))
    })))
    rule_priority                = optional(number)
    target_protocol              = optional(string)
    target_protocol_http_version = optional(string)
    target_type                  = optional(string)
  }))
  default     = null
  description = "Map of target group key to container port. More than one target disables blue-green deployments. Defaults to blue target with all default attributes injected."
}

variable "service_availability_zone_rebalancing_default" {
  type        = string
  default     = null
  description = "Availability Zone rebalancing setting for the ECS service. Null preserves AWS behavior."
  validation {
    condition     = var.service_availability_zone_rebalancing_default == null ? true : contains(["DISABLED", "ENABLED"], var.service_availability_zone_rebalancing_default)
    error_message = "Invalid Availability Zone rebalancing setting"
  }
}

variable "service_assign_public_ip_default" {
  type        = bool
  default     = null
  description = "Ignored for EC2 launch type. Defaults to the subnet default for Fargate."
}

variable "service_deployment_controller_circuit_breaker_enabled_default" {
  type        = bool
  default     = true
  description = "Ignored unless deployment controller type is ECS"
}

variable "service_deployment_controller_circuit_breaker_rollback_default" {
  type        = bool
  default     = true
  description = "Ignored unless deployment controller type is ECS"
}

variable "service_deployment_controller_type_default" {
  type        = string
  default     = "CODE_DEPLOY"
  description = "Ignored if more than one ELB target is specified"
  validation {
    condition     = contains(["CODE_DEPLOY", "ECS", "EXTERNAL"], var.service_deployment_controller_type_default)
    error_message = "Invalid deployment controller type"
  }
}

variable "service_deployment_maximum_percent_default" {
  type        = number
  default     = 200
  description = "Ignored for DAEMON scheduling strategy"
}

variable "service_deployment_minimum_healthy_percent_default" {
  type        = number
  default     = 100
  description = "Ignored for DAEMON scheduling strategy"
}

variable "service_desired_count_default" {
  type        = number
  default     = 1
  description = "Ignored for DAEMON scheduling strategy"
}

variable "service_ecs_cluster_key_default" {
  type        = string
  default     = null
  description = "Defaults to service key"
}

variable "service_ecs_task_definition_key_default" {
  type        = string
  default     = null
  description = "Defaults to service key"
}

variable "service_elb_health_check_grace_period_seconds_default" {
  type        = number
  default     = 300
  description = "Ignored unless attached to at least one target group"
}

variable "service_elb_target_container_name_default" {
  type        = string
  default     = null
  description = "Every service attached to an ELB must provide an ELB container name or a container map with a single container"
}

variable "service_elb_target_container_port_default" {
  type    = number
  default = 80
}

variable "service_execute_command_enabled_default" {
  type        = bool
  default     = true
  description = "To troubleshoot, see https://github.com/aws-containers/amazon-ecs-exec-checker"
}

variable "service_force_new_deployment_default" {
  type        = bool
  default     = true
  description = "Avoids several configuration headaches. Ignored for CODE_DEPLOY controller."
}

variable "service_iam_role_arn_elb_calls_default" {
  type        = string
  default     = null
  description = "Ignored if networking mode is awvpc"
}

variable "service_managed_tags_enabled_default" {
  type    = bool
  default = true
}

variable "service_propagate_tag_source_default" {
  type    = string
  default = "SERVICE"
  validation {
    condition     = contains(["SERVICE", "TASK_DEFINITION"], var.service_propagate_tag_source_default)
    error_message = "Invalid scheduling strategy"
  }
}

variable "service_scheduling_strategy_default" {
  type        = string
  default     = "REPLICA"
  description = "DAEMON is compatible with only ECS deployment controller and conflicts with desired count."
  validation {
    condition     = contains(["DAEMON", "REPLICA"], var.service_scheduling_strategy_default)
    error_message = "Invalid scheduling strategy"
  }
}

variable "service_sd_namespace_key_default" {
  type    = string
  default = null
}

variable "std_map" {
  type = object({
    access_title_map               = map(string)
    aws_account_id                 = string
    aws_region_name                = string
    config_name                    = string
    env                            = string
    iam_partition                  = string
    name_replace_regex             = string
    resource_name_prefix           = string
    resource_name_suffix           = string
    service_resource_access_action = map(map(map(list(string))))
    tags                           = map(string)
  })
}

variable "target_draining_to_unused_delay_seconds_default" {
  type    = number
  default = 300
}

variable "target_glb_failover_on_deregistration_or_unhealthy_default" {
  type    = bool
  default = false
}

variable "target_health_check_consecutive_fail_threshold_default" {
  type    = number
  default = 3
  validation {
    condition     = var.target_health_check_consecutive_fail_threshold_default >= 2 && var.target_health_check_consecutive_fail_threshold_default <= 10
    error_message = "Invalid fail threshold"
  }
}

variable "target_health_check_consecutive_success_threshold_default" {
  type    = number
  default = 3
  validation {
    condition     = var.target_health_check_consecutive_success_threshold_default >= 2 && var.target_health_check_consecutive_success_threshold_default <= 10
    error_message = "Invalid success threshold"
  }
}

variable "target_health_check_enabled_default" {
  type    = bool
  default = true
}

variable "target_health_check_http_path_default" {
  type        = string
  default     = "/health"
  description = "Ignored unless health check protocol is HTTP or HTTPS"
}

variable "target_health_check_interval_seconds_default" {
  type    = string
  default = 30
  validation {
    condition     = var.target_health_check_interval_seconds_default >= 5 && var.target_health_check_interval_seconds_default <= 300
    error_message = "Invalid health check interval"
  }
}

variable "target_health_check_no_response_timeout_seconds_default" {
  type        = number
  default     = 6
  description = "Default is for HTTP"
  validation {
    condition     = var.target_health_check_no_response_timeout_seconds_default >= 2 && var.target_health_check_no_response_timeout_seconds_default <= 120
    error_message = "Invalid health check interval"
  }
}

variable "target_health_check_port_default" {
  type        = number
  default     = null
  description = "defaults to traffic-port"
}

variable "target_health_check_protocol_default" {
  type        = string
  default     = null
  description = "Defaults to HTTP for target_protocol HTTP/HTTPS, all others TCP. Ignored for lambda targets."
  validation {
    condition     = var.target_health_check_protocol_default == null ? true : contains(["TCP", "HTTP", "HTTPS"], var.target_health_check_protocol_default)
    error_message = "Invalid health_check_protocol"
  }
}

variable "target_health_check_success_code_list_default" {
  type        = list(number)
  default     = [200, 201, 202, 203, 204, 205, 206, 207, 208, 226, 300, 301, 302, 303, 304, 307, 308, 401, 402, 403, 404, 405, 410]
  description = "Ingored unless health_check_protocol is HTTP/HTTPS"
}

variable "target_ip_use_v6_default" {
  type    = bool
  default = false
}

variable "target_lambda_multi_value_headers_enabled_default" {
  type    = bool
  default = false
}

variable "target_load_balancing_algorithm_type_default" {
  type        = string
  default     = "round_robin"
  description = "Ignored for network load balancers"
  validation {
    condition     = contains(["least_outstanding_requests", "round_robin", "weighted_random"], var.target_load_balancing_algorithm_type_default)
    error_message = "Invalid load_balancing_algorithm_type"
  }
}

variable "target_load_balancing_anomaly_mitigation_enabled_default" {
  type        = bool
  default     = null
  description = "Ignored for network load balancers. Only supported for weighted_random algorithm. Defaults to true if stickiness is also off."
}

variable "target_load_balancing_cross_zone_mode_default" {
  type    = string
  default = "use_load_balancer_configuration"
  validation {
    condition     = contains(["use_load_balancer_configuration", "false", "true"], var.target_load_balancing_cross_zone_mode_default)
    error_message = "Invalid cross-zone mode"
  }
}

variable "target_nlb_enable_proxy_protocol_v2_default" {
  type        = bool
  default     = false
  description = "Make sure target supports protocol headers before enabling this."
}

variable "target_nlb_preserve_client_ip_default" {
  type    = bool
  default = true
}

variable "target_nlb_terminate_connection_on_deregistration_timeout_default" {
  type        = bool
  default     = false
  description = "Ignored for UDP targets"
}

variable "target_nlb_terminate_connection_on_unhealthy_default" {
  type        = bool
  default     = true
  description = "Ignored for UDP targets"
}

variable "target_sticky_cookie_duration_seconds_default" {
  type        = number
  default     = 60 * 60 * 24
  description = "Ignored for Lambda targets"
}

variable "target_sticky_cookie_enabled_default" {
  type        = bool
  default     = false
  description = "Ignored for Lambda targets"
}

variable "target_sticky_cookie_name_default" {
  type        = string
  default     = null
  description = "Ignored for Lambda targets"
}

variable "target_sticky_type_default" {
  type        = string
  default     = null
  description = "Defaults to lb_cookie for target_protocol HTTP/HTTPS, source_ip otherwise. Cookie type is set, but not enabled by default. Ignored for Lambda targets."
  validation {
    condition = var.target_sticky_type_default == null ? true : contains([
      "lb_cookie", "app_cookie",                      # ALB
      "source_ip",                                    # NLB
      "source_ip_dest_ip", "source_ip_dest_ip_proto", # GWLB
    ], var.target_sticky_type_default)
    error_message = "Invalid sticky_type"
  }
}

variable "target_protocol_default" {
  type        = string
  default     = "HTTP"
  description = "Ignored for lambda targets"
  validation {
    condition     = contains(["GENEVE", "HTTP", "HTTPS", "TCP", "TCP_UDP", "TLS", "UDP"], var.target_protocol_default)
    error_message = "Invalid target protocol"
  }
}

variable "target_protocol_http_version_default" {
  type        = string
  default     = "HTTP1"
  description = "Ingored unless target protocol is HTTP or HTTPS"
  validation {
    condition     = contains(["GRPC", "HTTP1", "HTTP2"], var.target_protocol_http_version_default)
    error_message = "Invalid target protocol version"
  }
}

variable "target_type_default" {
  type        = string
  default     = "ip"
  description = "For awsvpc networking mode ip is required, for bridged networking instance is appropriate."
  validation {
    condition     = contains(["instance", "ip", "lambda", "alb"], var.target_type_default)
    error_message = "Invalid target_type"
  }
}

variable "target_warm_up_seconds_default" {
  type    = number
  default = 0
  validation {
    condition     = var.target_warm_up_seconds_default == 0 || var.target_warm_up_seconds_default >= 30 && var.target_warm_up_seconds_default <= 900
    error_message = "Invalid target_warm_up_seconds"
  }
}

variable "task_container_command_join_default" {
  type    = bool
  default = true
}

variable "task_container_entry_point_default" {
  type        = list(string)
  default     = null
  description = "These are typically specified in the Dockerfile for services"
}

variable "task_container_environment_file_list_default" {
  type    = list(string)
  default = []
}

variable "task_container_environment_map_default" {
  type    = map(string)
  default = {}
}

variable "task_container_image_default" {
  type    = string
  default = "public.ecr.aws/lts/ubuntu:latest"
}

variable "task_container_is_essential_default" {
  type    = bool
  default = true
}

variable "task_container_linux_capability_add_list_default" {
  type    = list(string)
  default = []
}

variable "task_container_linux_capability_drop_list_default" {
  type    = list(string)
  default = []
}

variable "task_container_linux_device_permission_list_default" {
  type    = list(string)
  default = []
}

variable "task_container_mount_point_map_default" {
  type = map(object({
    container_path = optional(string) # Defaults to key with _ replaced with /
    read_only      = optional(bool)
  }))
  default     = {}
  description = "If ECS ecs_exec_enabled, this will be merged with volumes at /var/lib/amazon and /var/log/amazon"
}

variable "task_container_mount_read_only_default" {
  type    = bool
  default = false
}

variable "task_container_port_map_default" {
  type = map(object({
    host_port = optional(number) # Defaults to container port (key)
    protocol  = optional(string)
  }))
  default = {
    80 = {
      host_port = null
      protocol  = null
    }
  }
}

variable "task_container_port_protocol_default" {
  type    = string
  default = "tcp"
  validation {
    condition     = contains(["tcp", "udp"], var.task_container_port_protocol_default)
    error_message = "Invalid protocol"
  }
}

variable "task_container_privileged_default" {
  type    = bool
  default = false
}

variable "task_container_read_only_root_file_system_default" {
  type        = bool
  default     = true
  description = "A critical severity finding if false"
}

variable "task_container_reserved_memory_gib_default" {
  type        = number
  default     = null
  description = "Defaults to task memory evenly divided between containers"
}

variable "task_container_reserved_num_vcpu_default" {
  type        = number
  default     = null
  description = "Defaults to CPU units for the task divided evenly by tasks"
}

variable "task_container_secret_map_default" {
  type    = map(string)
  default = {}
}

variable "task_container_username_default" {
  type    = string
  default = "ubuntu"
}

variable "task_docker_volume_map_default" {
  type = map(object({
    auto_provision_enabled = optional(bool)
    driver                 = optional(string)
    driver_option_map      = optional(map(string))
    label_map              = optional(map(string))
    scope                  = optional(string)
  }))
  default     = {}
  description = "If ECS ecs_exec_enabled, this will be merged with volumes at /var/lib/amazon and /var/log/amazon"
}

variable "task_docker_volume_auto_provision_enabled_default" {
  type        = bool
  default     = true
  description = "Ignored unless scope is shared"
}

variable "task_docker_volume_driver_default" {
  type    = string
  default = "local"
}

variable "task_docker_volume_driver_option_map_default" {
  type    = map(string)
  default = {}
}

variable "task_docker_volume_label_map_default" {
  type    = map(string)
  default = {}
}

variable "task_docker_volume_scope_default" {
  type    = string
  default = "task"
  validation {
    condition     = contains(["shared", "task"], var.task_docker_volume_scope_default)
    error_message = "invalid volume scope"
  }
}

variable "task_ecs_cluster_key_default" {
  type        = string
  default     = null
  description = "Defaults to the key for the task"
}

variable "task_ecs_exec_enabled_default" {
  type    = bool
  default = false
}

variable "task_efs_volume_map_default" {
  type = map(object({
    authorization_access_point_id = optional(string)
    authorization_iam_enabled     = optional(bool)
    file_system_id                = optional(string)
    root_directory                = optional(string)
    transit_encryption_enabled    = optional(bool)
    transit_encryption_port       = optional(number)
  }))
  default = {}
}

variable "task_efs_authorization_access_point_id_default" {
  type    = string
  default = null
}

variable "task_efs_authorization_iam_enabled_default" {
  type        = bool
  default     = true
  description = "Requires transit encryption"
}

variable "task_efs_file_system_id_default" {
  type    = string
  default = null
}

variable "task_efs_root_directory_default" {
  type        = string
  default     = "/"
  description = "Forced to root if an access point is configured"
}

variable "task_efs_transit_encryption_enabled_default" {
  type        = bool
  default     = true
  description = "Must be true if IAM is enabled"
}

variable "task_efs_transit_encryption_port_default" {
  type    = number
  default = null
}

variable "task_host_volume_map_default" {
  type = map(object({
    host_path = optional(string)
  }))
  default = {}
}

variable "task_iam_role_arn_execution_default" {
  type        = string
  default     = null
  description = "By default, the task execution role is the basic role from IAM data. This overrides the default."
}

variable "task_network_mode_default" {
  type    = string
  default = "awsvpc"
}

variable "task_resource_memory_gib_default" {
  type        = number
  default     = null
  description = "Required for Fargate, for EC2 defaults to instance_type_memory_gib - task_memory_host_gib_default"
  validation {
    condition     = var.task_resource_memory_gib_default == null ? true : var.task_resource_memory_gib_default >= 0.5
    error_message = "Invalid memory requirement: https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_definition_parameters.html#task_size"
  }
}

variable "task_resource_memory_host_gib_default" {
  type        = number
  default     = null
  description = "Memory remaining for host OS. Defaults to an empirical fit that is suitable for most applications."
}

variable "task_resource_num_vcpu_default" {
  type        = number
  default     = null
  description = "Required for Fargate, for EC2 defaults to number of CPUs for the instance x 1024"
  validation {
    condition     = var.task_resource_num_vcpu_default == null ? true : var.task_resource_num_vcpu_default >= 0.25
    error_message = "Invalid vCPU requirement: https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_definition_parameters.html#task_size"
  }
}

variable "task_schedule_expression_default" {
  type    = string
  default = null
}

variable "container_insights_disabled_cluster_keys" {
  type        = set(string)
  default     = []
  description = "App map keys for production EC2 clusters that opt out of Container Insights."
}

variable "use_fargate" {
  type    = bool
  default = false
}

variable "vpc_az_key_list_default" {
  type = list(string)
  default = [
    "a",
    "b",
  ]
}

variable "vpc_data_map" {
  type = map(object({
    name_simple           = string
    security_group_id_map = map(string)
    segment_map = map(object({
      route_public  = bool
      subnet_id_map = map(string)
      subnet_map = map(object({
        availability_zone_name = string
      }))
    }))
    vpc_assign_ipv6_cidr = bool
    vpc_cidr_block       = string
    vpc_id               = string
    vpc_ipv6_cidr_block  = string
  }))
}

variable "vpc_key_default" {
  type    = string
  default = null
}

variable "vpc_security_group_key_list_default" {
  type = list(string)
  default = [
    "internal_http_in",
    "world_all_out",
  ]
  description = "Security groups for the service"
}

variable "vpc_segment_key_default" {
  type    = string
  default = "internal"
}

variable "vpc_security_group_key_list_instance_default" {
  type = list(string)
  default = [
    "world_all_out",
  ]
  description = "Security groups for cluster instances and build projects"
}
