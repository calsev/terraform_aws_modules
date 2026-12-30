# Which buildspec ImageManifest runs. A pipeline that deploys the published digest
# runs this module's spec, so an execution of an older commit, whose own spec
# exports the digest only in staging, still exports it.

mock_provider "aws" {
  override_during = plan
}

# The builds and their role are not under test
override_module {
  target = module.code_build
  outputs = {
    data = { app = { build_map = {} } }
  }
}

override_module {
  target = module.image_build_role
  outputs = {
    data = { iam_role_arn = "arn:aws:iam::123456789012:role/image" }
  }
}

variables {
  build_image_ecr_repo_key_default           = "repo"
  build_image_environment_key_prefix_default = "BUILD_"
  build_image_tag_base_default               = "stg"
  build_source_build_spec_manifest_default   = "ci_cd/spec/image_manifest.yml"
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
  ecr_data_map = {
    repo = {
      policy_map = {}
      repo_url   = "123456789012.dkr.ecr.us-east-1.amazonaws.com/repo"
    }
  }
  repo_map = {
    app = {}
  }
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
}

run "a_deploying_pipeline_exports_the_digest_whatever_the_commit" {
  command = plan

  variables {
    build_image_tag_base_default = "com"
    repo_map = {
      app = { export_deploy_digest = true }
    }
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
      yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).env["exported-variables"] == ["PUBLISHED_DIGEST"] &&
      length(regexall("batch-get-image", one(yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).phases.post_build.commands))) == 1 &&
      output.data["app"].build_stage_list[1].action_map.Deploy.configuration_build_project_key == "pipe_image_manifest"
    )
    error_message = "A deploying pipeline's ImageManifest must run the module's spec, which exports the published digest in every environment."
  }
}

run "other_pipelines_run_the_commit_spec" {
  command = plan

  assert {
    condition     = local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec == "ci_cd/spec/image_manifest.yml"
    error_message = "A pipeline that deploys no pinned digest keeps the commit's manifest spec."
  }
}

run "staging_completes_only_its_own_image_tag" {
  command = plan

  variables {
    std_map                      = merge(var.std_map, { env = "staging" })
    build_image_tag_base_default = "staging"
  }

  assert {
    condition     = length(output.data["app"].completion_stage_list) == 1
    error_message = "The staging image tag must get the completion stage."
  }
}

run "staging_skips_completion_for_another_image_tag" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "staging" })
  }

  assert {
    condition     = length(output.data["app"].completion_stage_list) == 0
    error_message = "The completion stage must use an image tag of the module's own environment."
  }
}

run "manifest_uses_configured_keys" {
  command = plan

  variables {
    build_image_build_arch_list_default = ["amd", "arm"]
    repo_map = {
      app = {
        export_deploy_digest           = true
        image_environment_key_repo_url = "REGISTRY_PATH"
        image_environment_key_tag      = "VERSION"
      }
    }
  }

  assert {
    condition = (
      local.create_build_map["app"].build_map["pipe_image_manifest"].environment_variable_map["BUILD_REGISTRY_PATH"].value == var.ecr_data_map["repo"].repo_url &&
      local.create_build_map["app"].build_map["pipe_image_manifest"].environment_variable_map["BUILD_VERSION"].value == "stg" &&
      strcontains(one(yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).phases.post_build.commands), "$${BUILD_REGISTRY_PATH#*/}") &&
      strcontains(one(yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).phases.post_build.commands), "$${BUILD_VERSION:?}")
    )
    error_message = "The publish lookup must use the repository and tag keys supplied to the manifest project."
  }

  assert {
    condition = {
      for key, setting in one(flatten([
        for stage in output.data["app"].build_stage_list : [stage.action_map.Deploy.configuration_build_environment_map]
        if stage.name == "ImageManifest"
      ])) : key => setting.value
      } == {
      BUILD_AMD_DIGEST = "#{ImageBuildAmd.PUBLISHED_DIGEST}"
      BUILD_ARM_DIGEST = "#{ImageBuildArm.PUBLISHED_DIGEST}"
    }
    error_message = "The manifest action must pass each architecture's digest using the configured prefix."
  }
}
