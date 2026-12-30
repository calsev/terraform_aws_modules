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
  create_bus_map = {
    for k, v in local.lx_map : k => v if v.schedule_expression != null # TODO: Other event types
  }
  l0_map = {
    for k, v in var.task_map : k => v
  }
  l1_map = {
    for k, v in local.l0_map : k => merge(v, module.name_map.data[k], {
      docker_volume_map      = v.docker_volume_map == null ? var.task_docker_volume_map_default : v.docker_volume_map
      ecs_cluster_key        = v.ecs_cluster_key == null ? var.task_ecs_cluster_key_default == null ? k : var.task_ecs_cluster_key_default : v.ecs_cluster_key
      ecs_exec_enabled       = v.ecs_exec_enabled == null ? var.task_ecs_exec_enabled_default : v.ecs_exec_enabled
      efs_volume_map         = v.efs_volume_map == null ? var.task_efs_volume_map_default : v.efs_volume_map
      host_volume_map        = v.host_volume_map == null ? var.task_host_volume_map_default : v.host_volume_map
      iam_role_arn_execution = v.iam_role_arn_execution == null ? var.task_iam_role_arn_execution_default == null ? var.iam_data.iam_role_arn_ecs_task_execution : var.task_iam_role_arn_execution_default : v.iam_role_arn_execution
      network_mode           = v.network_mode == null ? var.task_network_mode_default : v.network_mode
      schedule_expression    = v.schedule_expression == null ? var.task_schedule_expression_default : v.schedule_expression
    })
  }
  l2_map = {
    for k, v in local.l0_map : k => {
      capability_type = var.ecs_cluster_data[local.l1_map[k].ecs_cluster_key].capability_type
      docker_volume_map = merge(
        {
          for k_vol, v_vol in local.l1_map[k].docker_volume_map : k_vol => merge(v_vol, {
            driver            = v_vol.driver == null ? var.task_docker_volume_driver_default : v_vol.driver
            driver_option_map = v_vol.driver_option_map == null ? var.task_docker_volume_driver_option_map_default : v_vol.driver_option_map
            label_map         = v_vol.label_map == null ? var.task_docker_volume_label_map_default : v_vol.label_map
            scope             = v_vol.scope == null ? var.task_docker_volume_scope_default : v_vol.scope
          })
        },
        local.l1_map[k].ecs_exec_enabled ? {
          "var_lib_amazon" = {
            driver            = "local"
            driver_option_map = {}
            label_map         = {}
            scope             = "task"
          }
          "var_log_amazon" = {
            driver            = "local"
            driver_option_map = {}
            label_map         = {}
            scope             = "task"
          }
        } : {}
      )
      ecs_cluster_arn = var.ecs_cluster_data[local.l1_map[k].ecs_cluster_key].ecs_cluster_arn
      efs_volume_map = {
        for name, volume_data in local.l1_map[k].efs_volume_map : name => merge(volume_data, {
          authorization_access_point_id = volume_data.authorization_access_point_id == null ? var.task_efs_authorization_access_point_id_default : volume_data.authorization_access_point_id
          authorization_iam_enabled     = volume_data.authorization_iam_enabled == null ? var.task_efs_authorization_iam_enabled_default : volume_data.authorization_iam_enabled
          file_system_id                = volume_data.file_system_id == null ? var.task_efs_file_system_id_default : volume_data.file_system_id
          transit_encryption_enabled    = volume_data.transit_encryption_enabled == null ? var.task_efs_transit_encryption_enabled_default : volume_data.transit_encryption_enabled
          transit_encryption_port       = volume_data.transit_encryption_port == null ? var.task_efs_transit_encryption_port_default : volume_data.transit_encryption_port
        })
      }
    }
  }
  l3_map = {
    for k, v in local.l0_map : k => {
      docker_volume_map = {
        for k_vol, v_vol in local.l2_map[k].docker_volume_map : k_vol => merge(v_vol, {
          auto_provision_enabled = v_vol.scope == "shared" ? v_vol.auto_provision_enabled == null ? var.task_docker_volume_auto_provision_enabled_default : v_vol.auto_provision_enabled : null
        })
      }
      efs_volume_map = {
        for name, volume_data in local.l2_map[k].efs_volume_map : name => merge(volume_data, {
          root_directory = volume_data.authorization_access_point_id != null ? "/" : volume_data.root_directory == null ? var.task_efs_root_directory_default : volume_data.root_directory
        })
      }
      resource_instance_type_memory_gib = local.l2_map[k].capability_type == "FARGATE" ? null : var.ecs_cluster_data[local.l1_map[k].ecs_cluster_key].instance_template.instance_type_memory_gib
      resource_num_vcpu_default         = local.l2_map[k].capability_type == "FARGATE" ? null : var.ecs_cluster_data[local.l1_map[k].ecs_cluster_key].instance_template.instance_type_num_vcpu
    }
  }
  l4_map = {
    for k, v in local.l0_map : k => {
      # This is fit on max(host memory for t4g, t3a, m7a) for all instance sizes 0.5 to 768 GiB with a slack of at least 20 MiB.
      resource_memory_host_gib_default = local.l2_map[k].capability_type == "FARGATE" ? null : ceil(92 + 0.063 * local.l3_map[k].resource_instance_type_memory_gib * 1024 + -0.000000022 * pow(local.l3_map[k].resource_instance_type_memory_gib * 1024, 2)) / 1024
      resource_num_vcpu                = v.resource_num_vcpu == null ? var.task_resource_num_vcpu_default == null ? local.l3_map[k].resource_num_vcpu_default : var.task_resource_num_vcpu_default : v.resource_num_vcpu
    }
  }
  l5_map = {
    for k, v in local.l0_map : k => {
      resource_memory_host_gib = local.l2_map[k].capability_type == "FARGATE" ? null : v.resource_memory_host_gib == null ? var.task_resource_memory_host_gib_default == null ? local.l4_map[k].resource_memory_host_gib_default : var.task_resource_memory_host_gib_default : v.resource_memory_host_gib
    }
  }
  l6_map = {
    for k, v in local.l0_map : k => {
      resource_memory_gib_default = local.l2_map[k].capability_type == "FARGATE" ? null : var.ecs_cluster_data[local.l1_map[k].ecs_cluster_key].instance_template.instance_type_memory_gib - local.l5_map[k].resource_memory_host_gib
    }
  }
  l7_map = {
    for k, v in local.l0_map : k => {
      resource_memory_gib = v.resource_memory_gib == null ? var.task_resource_memory_gib_default == null ? local.l6_map[k].resource_memory_gib_default : var.task_resource_memory_gib_default : v.resource_memory_gib
    }
  }
  l8_map = {
    for k, v in local.l0_map : k => {
      container_definition_list = [
        for k_def, v_def in v.container_definition_map : {
          command = v_def.command_list == null ? null : (v_def.command_join == null ? var.task_container_command_join_default : v_def.command_join) ? [
            join(" && ", v_def.command_list)
          ] : v_def.command_list
          cpu        = (v_def.reserved_num_vcpu == null ? var.task_container_reserved_num_vcpu_default == null ? local.l4_map[k].resource_num_vcpu / length(v.container_definition_map) : var.task_container_reserved_num_vcpu_default : v_def.reserved_num_vcpu) * 1024
          entryPoint = v_def.entry_point == null ? var.task_container_entry_point_default : v_def.entry_point
          environment = [
            for k, v in merge(
              {
                AWS_DEFAULT_REGION = var.std_map.aws_region_name
                AWS_REGION         = var.std_map.aws_region_name
              },
              v_def.environment_map == null ? var.task_container_environment_map_default : v_def.environment_map
              ) : {
              name  = k
              value = v
            }
          ]
          environmentFiles = [
            for file in v_def.environment_file_list == null ? var.task_container_environment_file_list_default : v_def.environment_file_list : file
          ]
          essential = v_def.is_essential == null ? var.task_container_is_essential_default : v_def.is_essential
          hostname  = v_def.hostname
          image     = v_def.image != null ? v_def.image : var.task_container_image_default
          linuxParameters = {
            capabilities = {
              add  = v_def.linux_capability_add_list == null ? var.task_container_linux_capability_add_list_default : v_def.linux_capability_add_list
              drop = v_def.linux_capability_drop_list == null ? var.task_container_linux_capability_drop_list_default : v_def.linux_capability_drop_list
            }
            devices = [
              for k_dev, v_dev in v_def.linux_device_map : {
                hostPath      = k_dev
                containerPath = v_dev.container_path == null ? k_dev : v_dev.container_path
                permissions   = v_dev.permission_list == null ? var.task_container_linux_device_permission_list_default : v_dev.permission_list
              }
            ]
            initProcessEnabled = true
          }
          logConfiguration = {
            logDriver = "awslogs"
            options = {
              awslogs-group         = module.task_log.data[k].log_group_name
              awslogs-region        = var.std_map.aws_region_name
              awslogs-stream-prefix = local.l1_map[k].name_context
            }
          }
          memoryReservation = (v_def.reserved_memory_gib == null ? var.task_container_reserved_memory_gib_default == null ? local.l7_map[k].resource_memory_gib / length(v.container_definition_map) : var.task_container_reserved_memory_gib_default : v_def.reserved_memory_gib) * 1024
          mountPoints = concat(
            [
              for k_mount, v_mount in v_def.mount_point_map == null ? var.task_container_mount_point_map_default : v_def.mount_point_map : {
                containerPath = v_mount.container_path == null ? "/${replace(k_mount, "_", "/")}" : v_mount.container_path
                readOnly      = v_mount.read_only == null ? var.task_container_mount_read_only_default : v_mount.read_only
                sourceVolume  = k_mount
              }
            ],
            local.l1_map[k].ecs_exec_enabled ? [
              {
                containerPath = "/var/lib/amazon"
                readOnly      = false
                sourceVolume  = "var_lib_amazon"
              },
              {
                containerPath = "/var/log/amazon"
                readOnly      = false
                sourceVolume  = "var_log_amazon"
              },
            ] : [],
          )
          name = k_def
          portMappings = [
            for k_port, v_port in v_def.port_map == null ? var.task_container_port_map_default : v_def.port_map : {
              containerPort = tonumber(k_port)
              hostPort      = tonumber(v_port.host_port == null ? k_port : v_port.host_port)
              protocol      = v_port.protocol == null ? var.task_container_port_protocol_default : v_port.protocol
            }
          ]
          privileged             = v_def.privileged == null ? var.task_container_privileged_default : v_def.privileged
          readonlyRootFilesystem = v_def.read_only_root_file_system == null ? var.task_container_read_only_root_file_system_default : v_def.read_only_root_file_system
          secrets = [
            for k_secret, v_secret in v_def.secret_map == null ? var.task_container_secret_map_default : v_def.secret_map :
            {
              name      = k_secret
              valueFrom = v_secret
            }
          ]
          systemControls = []
          user           = v_def.username == null ? var.task_container_username_default : v_def.username
          volumesFrom    = []
        }
      ]
    }
  }
  lx_map = {
    for k, v in local.l0_map : k =>
    merge(local.l1_map[k], local.l2_map[k], local.l3_map[k], local.l4_map[k], local.l5_map[k], local.l6_map[k], local.l7_map[k], local.l8_map[k])
  }
  o1_map = {
    for k, v in local.lx_map : k => {
      task_def_arn_split             = split(":", aws_ecs_task_definition.this_task[k].arn) # Get rid of version number at end
      task_definition_arn_latest_rev = aws_ecs_task_definition.this_task[k].arn
    }
  }
  o2_map = {
    for k, v in local.lx_map : k => {
      task_definition_arn_latest = join(":", slice(local.o1_map[k].task_def_arn_split, 0, length(local.o1_map[k].task_def_arn_split) - 1))
    }
  }
  # The payload a deployment registers, built from the same configured values as the
  # task resource, never from AWS's read-back of it, which can report empty maps as null.
  # Iterating the resource makes the payload wait for the apply that creates the family.
  # This avoids granting the build role account-wide DescribeTaskDefinition access.
  registration_map = {
    for k, _ in aws_ecs_task_definition.this_task : k => {
      family = local.lx_map[k].name_effective
      containerDefinitions = [
        for container in local.lx_map[k].container_definition_list : {
          for field, value in container : field => value if value != null
        }
      ]
      cpu                     = tostring(local.lx_map[k].resource_num_vcpu * 1024)
      memory                  = tostring(local.lx_map[k].resource_memory_gib * 1024)
      networkMode             = local.lx_map[k].network_mode
      requiresCompatibilities = [local.lx_map[k].capability_type]
      executionRoleArn        = local.lx_map[k].iam_role_arn_execution
      taskRoleArn             = module.task_role[k].data.iam_role_arn
      tags                    = [for key, value in local.lx_map[k].tags : { key = key, value = value }]
      volumes = concat(
        [
          for name, volume in local.lx_map[k].docker_volume_map : {
            name = name
            # Empty driver options and labels are left out.
            dockerVolumeConfiguration = merge(
              {
                driver = volume.driver
                scope  = volume.scope
              },
              length(volume.driver_option_map) == 0 ? {} : { driverOpts = volume.driver_option_map },
              length(volume.label_map) == 0 ? {} : { labels = volume.label_map },
              volume.auto_provision_enabled == null ? {} : { autoprovision = volume.auto_provision_enabled },
            )
          }
        ],
        [
          for name, volume in local.lx_map[k].efs_volume_map : {
            name = name
            efsVolumeConfiguration = merge(
              {
                fileSystemId      = volume.file_system_id
                rootDirectory     = volume.root_directory
                transitEncryption = volume.transit_encryption_enabled ? "ENABLED" : "DISABLED"
              },
              volume.transit_encryption_port == null ? {} : { transitEncryptionPort = tonumber(volume.transit_encryption_port) },
              volume.authorization_access_point_id == null ? {} : {
                authorizationConfig = {
                  accessPointId = volume.authorization_access_point_id
                  iam           = volume.authorization_iam_enabled ? "ENABLED" : "DISABLED"
                }
              },
            )
          }
        ],
        [
          for name, volume in local.lx_map[k].host_volume_map : merge(
            { name = name },
            volume.host_path == null ? {} : { host = { sourcePath = volume.host_path } },
          )
        ],
      )
    }
  }
  output_data = {
    for k, v in local.lx_map : k => merge(
      v,
      {
        for k_o, v_o in local.o1_map[k] : k_o => v_o if !contains(["task_def_arn_split"], k_o)
      },
      local.o2_map[k],
      {
        event = v.schedule_expression == null ? null : module.this_event_bus.data[k]
        log   = module.task_log.data[k]
        role  = module.task_role[k].data
      },
    )
  }
}
