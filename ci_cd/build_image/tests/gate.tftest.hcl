# Where a pipeline's Terraform gate (modules/ci_cd/apply_gate) sits among the image
# stages: in a stg or prd pipeline, before ImageBuild. Only stg records completion.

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

run "a_stg_pipeline_waits_before_the_image_build" {
  command = plan

  assert {
    condition     = join(" > ", [for stage in output.data["app"].build_stage_list : stage.name]) == "Terraform > ImageBuild > ImageManifest"
    error_message = "A stg image pipeline must wait for its Terraform run before ImageBuild."
  }

  assert {
    condition = (
      output.data["app"].build_stage_list[2].action_map.Deploy.configuration_build_environment_map.BUILD_AMD_DIGEST.value == "#{ImageBuildAmd.PUBLISHED_DIGEST}" &&
      output.data["app"].build_stage_list[2].action_map.Deploy.configuration_build_environment_map.BUILD_ARM_DIGEST.value == "#{ImageBuildArm.PUBLISHED_DIGEST}" &&
      one(output.data["app"].completion_stage_list).name == "ImageComplete" &&
      one(output.data["app"].completion_stage_list).action_map.Complete.configuration_build_project_key == "pipe_image_complete" &&
      one(output.data["app"].completion_stage_list).action_map.Complete.configuration_build_environment_map.COMPLETION_DIGEST.value == "#{ImageManifestDeploy.PUBLISHED_DIGEST}" &&
      local.create_build_map["app"].build_map["pipe_image_complete"].source_build_spec == "ci_cd/spec/image_complete.yml" &&
      local.create_build_map["app"].build_map["pipe_image_complete"].environment_variable_map.BUILD_REPO_URL.value == var.ecr_data_map["repo"].repo_url
    )
    error_message = "The manifest and final action must use this execution's published digests."
  }
}

run "a_prd_pipeline_waits_before_the_image_build" {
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

  assert {
    condition     = length(output.data["app"].completion_stage_list) == 0 && !contains(keys(local.create_build_map["app"].build_map), "pipe_image_complete")
    error_message = "Production must not move stg completion tags."
  }

  assert {
    condition     = join(" > ", [for stage in output.data["app"].build_stage_list : stage.name]) == "Terraform > ImageBuild > ImageManifest"
    error_message = "A prd image pipeline must wait for its Terraform run before ImageBuild."
  }
}

run "a_dev_pipeline_does_not_wait" {
  command = plan

  variables {
    build_image_tag_base_default = "dev"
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
  }

  assert {
    condition     = length(output.data["app"].completion_stage_list) == 0 && !contains(keys(local.create_build_map["app"].build_map), "pipe_image_complete")
    error_message = "Dev must not move stg completion tags."
  }

  assert {
    condition     = join(" > ", [for stage in output.data["app"].build_stage_list : stage.name]) == "ImageBuild > ImageManifest"
    error_message = "A dev image pipeline must not wait for a Terraform run."
  }
}
