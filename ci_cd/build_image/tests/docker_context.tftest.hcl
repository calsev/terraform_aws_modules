# An app that names its Docker context needs no build specs of its own.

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
  build_image_docker_context_path_default    = "app/api"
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

run "the_module_builds_and_publishes_the_image" {
  command = plan

  assert {
    condition = alltrue([
      for project in ["pipe_image_amd", "pipe_image_arm"] : (
        strcontains(yamldecode(local.create_build_map["app"].build_map[project].source_build_spec).phases.build.commands[1], "docker build --platform \"$${BUILD_ARCH:?}\"") &&
        strcontains(yamldecode(local.create_build_map["app"].build_map[project].source_build_spec).phases.build.commands[1], "--tag \"$${BUILD_REPO_URL}:$${BUILD_TAG:?}\" \"app/api\"") &&
        yamldecode(local.create_build_map["app"].build_map[project].source_build_spec).phases.build.commands[2] == "docker push \"$${BUILD_REPO_URL}:$${BUILD_TAG}\""
      )
    ])
    error_message = "Each architecture must build the context and push its own tag, with the configured keys."
  }
  assert {
    condition     = yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).phases.build.commands[1] == "docker buildx imagetools create --tag \"$${BUILD_REPO_URL}:$${BUILD_TAG:?}\" \"$${BUILD_REPO_URL}@$${BUILD_AMD_DIGEST:?}\" \"$${BUILD_REPO_URL}@$${BUILD_ARM_DIGEST:?}\""
    error_message = "The manifest must combine the images this execution built."
  }
  assert {
    condition = { for k, v in one(flatten([for stage in output.data["app"].build_stage_list : [stage.action_map.Deploy.configuration_build_environment_map] if stage.name == "ImageManifest"])) : k => v.value } == {
      BUILD_AMD_DIGEST = "#{ImageBuildAmd.PUBLISHED_DIGEST}"
      BUILD_ARM_DIGEST = "#{ImageBuildArm.PUBLISHED_DIGEST}"
    }
    error_message = "The manifest action must get each architecture's digest."
  }
  assert {
    condition     = length(output.data["app"].completion_stage_list) == 0
    error_message = "No stage may need a spec from the repo."
  }
}

run "one_architecture_and_a_pinned_deploy" {
  command = plan

  variables {
    repo_map = {
      app = {
        export_deploy_digest  = true
        image_build_arch_list = ["arm"]
      }
    }
  }

  assert {
    condition = (
      !contains(keys(local.create_build_map["app"].build_map), "pipe_image_amd") &&
      yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).phases.build.commands[1] == "docker buildx imagetools create --tag \"$${BUILD_REPO_URL}:$${BUILD_TAG:?}\" \"$${BUILD_REPO_URL}@$${BUILD_ARM_DIGEST:?}\"" &&
      yamldecode(local.create_build_map["app"].build_map["pipe_image_manifest"].source_build_spec).env["exported-variables"] == ["PUBLISHED_DIGEST"]
    )
    error_message = "A pinned deploy must take the digest of the module's own manifest."
  }
}
