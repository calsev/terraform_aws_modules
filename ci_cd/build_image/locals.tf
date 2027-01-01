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
  create_build_map = {
    for k, v in local.lx_map : k => merge(v, {
      build_map = {
        for k_build, v_build in v.build_map : k_build => merge(v_build, {
          environment_variable_map = merge(
            {
              ("${v.image_environment_key_prefix}ENV") = {
                type  = "PLAINTEXT"
                value = var.std_map.env
              }
            },
            var.build_environment_variable_map_default,
            v_build.environment_variable_map,
          )
          iam_role_arn = module.image_build_role[k].data.iam_role_arn
        })
      }
    })
  }
  l0_map = {
    for k, v in var.repo_map : k => v
  }
  l1_map = {
    for k, v in local.l0_map : k => merge(v, module.name_map.data[k], {
      build_environment_size          = v.build_environment_size == null ? var.build_environment_size_default : v.build_environment_size
      code_star_connection_key        = v.code_star_connection_key == null ? var.build_code_star_connection_key_default : v.code_star_connection_key
      image_build_arch_list           = v.image_build_arch_list == null ? var.build_image_build_arch_list_default : v.image_build_arch_list
      image_docker_context_path       = v.image_docker_context_path == null ? var.build_image_docker_context_path_default : v.image_docker_context_path
      image_ecr_repo_key              = v.image_ecr_repo_key == null ? var.build_image_ecr_repo_key_default : v.image_ecr_repo_key
      image_environment_key_prefix    = v.image_environment_key_prefix == null ? var.build_image_environment_key_prefix_default : v.image_environment_key_prefix
      image_environment_variable_list = v.image_environment_variable_list == null ? var.build_image_environment_variable_list_default : v.image_environment_variable_list
      image_tag_base                  = v.image_tag_base == null ? var.build_image_tag_base_default : v.image_tag_base
      vpc_access                      = v.vpc_access == null ? var.build_vpc_access_default : v.vpc_access
    })
  }
  l2_map = {
    for k, v in local.l0_map : k => {
      # The repo's own completion spec finishes a staging release. A repo that leaves its builds to the module has none.
      completion_enabled             = startswith(var.std_map.env, "st") && local.l1_map[k].image_tag_base == var.std_map.env && local.l1_map[k].image_docker_context_path == null
      image_environment_key_arch     = "${local.l1_map[k].image_environment_key_prefix}${v.image_environment_key_arch == null ? var.build_image_environment_key_arch_default : v.image_environment_key_arch}"
      image_environment_key_repo_url = "${local.l1_map[k].image_environment_key_prefix}${v.image_environment_key_repo_url == null ? var.build_image_environment_key_repo_url_default : v.image_environment_key_repo_url}"
      image_environment_key_tag      = "${local.l1_map[k].image_environment_key_prefix}${v.image_environment_key_tag == null ? var.build_image_environment_key_tag_default : v.image_environment_key_tag}"
    }
  }
  l3_map = {
    for k, v in local.l0_map : k => {
      # Each action exports the digest it pushed before the next execution
      # can enter that stage. CodePipeline namespaces belong to one execution.
      arch_digest_map = {
        for arch in local.l1_map[k].image_build_arch_list : arch => "#{ImageBuild${title(arch)}.PUBLISHED_DIGEST}"
        if local.l2_map[k].completion_enabled || local.l1_map[k].image_docker_context_path != null
      }
      environment_variable_map_repo_url = local.l1_map[k].image_ecr_repo_key == null ? null : {
        (local.l2_map[k].image_environment_key_repo_url) = {
          type  = "PLAINTEXT"
          value = var.ecr_data_map[local.l1_map[k].image_ecr_repo_key].repo_url
        }
      }
      source_build_spec_image = local.l1_map[k].image_docker_context_path == null ? v.source_build_spec_image == null ? var.build_source_build_spec_image_default : v.source_build_spec_image : templatefile("${path.module}/docker_image.yml", {
        arch_key     = local.l2_map[k].image_environment_key_arch
        context_path = local.l1_map[k].image_docker_context_path
        repo_key     = local.l2_map[k].image_environment_key_repo_url
        tag_key      = local.l2_map[k].image_environment_key_tag
      })
      source_build_spec_manifest = local.l1_map[k].image_docker_context_path != null ? templatefile("${path.module}/docker_manifest.yml", {
        digest_key_list = [for arch in local.l1_map[k].image_build_arch_list : "${local.l1_map[k].image_environment_key_prefix}${upper(arch)}_DIGEST"]
        repo_key        = local.l2_map[k].image_environment_key_repo_url
        tag_key         = local.l2_map[k].image_environment_key_tag
        }) : v.export_deploy_digest ? templatefile("${path.module}/image_manifest_deploy.yml", {
        repo_key = local.l2_map[k].image_environment_key_repo_url
        tag_key  = local.l2_map[k].image_environment_key_tag
      }) : v.source_build_spec_manifest == null ? var.build_source_build_spec_manifest_default : v.source_build_spec_manifest
    }
  }
  l4_map = {
    for k, v in local.l0_map : k => {
      build_map = merge(
        # Create a build array for each repo, injecting common values for the repo
        contains(local.l1_map[k].image_build_arch_list, "amd") ? {
          pipe_image_amd = merge(local.l1_map[k], local.repo_build_image_common, {
            environment_type = "cpu-amd-amazon-${local.l1_map[k].build_environment_size}"
            environment_variable_map = merge(
              {
                (local.l2_map[k].image_environment_key_arch) = {
                  type  = "PLAINTEXT"
                  value = "linux/amd64"
                }
                (local.l2_map[k].image_environment_key_tag) = {
                  type  = "PLAINTEXT"
                  value = "${local.l1_map[k].image_tag_base}-amd"
                }
              },
              local.l3_map[k].environment_variable_map_repo_url,
            )
            source_build_spec = local.l3_map[k].source_build_spec_image
          })
        } : {},
        contains(local.l1_map[k].image_build_arch_list, "arm") ? {
          pipe_image_arm = merge(local.l1_map[k], local.repo_build_image_common, {
            environment_type = "cpu-arm-amazon-${local.l1_map[k].build_environment_size}"
            environment_variable_map = merge(
              {
                (local.l2_map[k].image_environment_key_arch) = {
                  type  = "PLAINTEXT"
                  value = "linux/arm64"
                }
                (local.l2_map[k].image_environment_key_tag) = {
                  type  = "PLAINTEXT"
                  value = "${local.l1_map[k].image_tag_base}-arm"
                }
              },
              local.l3_map[k].environment_variable_map_repo_url,
            )
            source_build_spec = local.l3_map[k].source_build_spec_image
          })
        } : {},
        {
          pipe_image_manifest = merge(local.repo_build_image_common, {
            environment_variable_map = merge(
              {
                (local.l2_map[k].image_environment_key_arch) = {
                  type = "PLAINTEXT"
                  value = join(",", [
                    for arch in local.l1_map[k].image_build_arch_list :
                    arch == "amd" ? "linux/amd64" : "linux/arm64"
                  ])
                }
                (local.l2_map[k].image_environment_key_tag) = {
                  type  = "PLAINTEXT"
                  value = local.l1_map[k].image_tag_base
                }
              },
              local.l3_map[k].environment_variable_map_repo_url,
            )
            source_build_spec = local.l3_map[k].source_build_spec_manifest
          })
        },
        local.l2_map[k].completion_enabled ? {
          pipe_image_complete = {
            environment_variable_map = local.l3_map[k].environment_variable_map_repo_url
            source_build_spec        = "ci_cd/spec/image_complete.yml"
            source_type              = "CODEPIPELINE"
          }
        } : {},
      )
    }
  }
  lx_map = {
    for k, _ in local.l0_map : k => merge(local.l1_map[k], local.l2_map[k], local.l3_map[k], local.l4_map[k])
  }
  output_data = {
    for k, v in local.lx_map : k => merge(
      {
        for k_attr, v_attr in v : k_attr => v_attr if !contains(["environment_variable_map_repo_url", "arch_digest_map", "completion_enabled"], k_attr)
      },
      module.code_build.data[k],
      {
        # Apply before the first push. The staging manifest uses pinned inputs
        # because ImageBuild can start again while ImageManifest is running.
        build_stage_list = concat(module.apply_gate.data.stage_list, [
          {
            action_map = {
              for arch in v.image_build_arch_list : title(arch) => {
                configuration_build_environment_map = {
                  for v in local.l1_map[k].image_environment_variable_list : v => {
                    type  = "PLAINTEXT"
                    value = "#{variables.${v}}"
                  }
                }
                configuration_build_project_key = "pipe_image_${lower(arch)}"
              }
            }
            name = "ImageBuild"
          },
          {
            action_map = {
              Deploy = {
                configuration_build_environment_map = merge({
                  for v in local.l1_map[k].image_environment_variable_list : v => {
                    type  = "PLAINTEXT"
                    value = "#{variables.${v}}"
                  }
                  }, {
                  for arch, digest in v.arch_digest_map : "${v.image_environment_key_prefix}${upper(arch)}_DIGEST" => {
                    type  = "PLAINTEXT"
                    value = digest
                  }
                })
                configuration_build_project_key = "pipe_image_manifest"
              }
            }
            name = "ImageManifest"
          },
        ])
        # The caller appends this after its deploy stages, if any.
        completion_stage_list = v.completion_enabled ? [
          {
            name = "ImageComplete"
            action_map = {
              Complete = {
                configuration_build_project_key = "pipe_image_complete"
                configuration_build_environment_map = {
                  COMPLETION_DIGEST = {
                    type  = "PLAINTEXT"
                    value = "#{ImageManifestDeploy.PUBLISHED_DIGEST}"
                  }
                }
              }
            }
          },
        ] : []
        role = module.image_build_role[k].data
      }
    )
  }
  repo_build_image_common = {
    environment_privileged_mode = true
    source_type                 = "CODEPIPELINE"
  }
}
