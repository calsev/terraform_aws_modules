mock_provider "aws" {
  override_during = plan
}

mock_provider "random" {
  override_during = plan
}

# Its IAM policies need the real std_map access actions, and are not under test
override_module {
  target = module.webhook_secret
  outputs = {
    data       = { app_webhook = {} }
    secret_map = {}
  }
}

variables {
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
  pipe_iam_role_arn_default = "arn:aws:iam::123456789012:role/pipe"
  pipe_map = {
    app = {
      stage_list = [
        {
          action_map = {
            Build = {
              category                         = "Build"
              configuration_build_project_name = "build"
            }
          }
          name = "Build"
        },
      ]
    }
  }
  pipe_source_code_star_connection_key_default = "github"
  pipe_source_repository_id_default            = "owner/repo"
  pipe_webhook_enabled_default                 = false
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

run "every_push_starts_the_pipeline_by_default" {
  command = plan

  # Not an empty block: the provider sends one as an empty filter, which UpdatePipeline
  # refuses, so a pipeline that drops its filter could not be updated
  assert {
    condition     = length(aws_codepipeline.this_pipeline["app"].trigger[0].git_configuration[0].push[0].file_paths) == 0
    error_message = "Without file paths, the push trigger must have no file_paths block."
  }
}

run "empty_file_path_lists_send_no_filter" {
  command = plan

  variables {
    pipe_map = {
      app = {
        stage_list = [
          {
            action_map = {
              Build = {
                category                         = "Build"
                configuration_build_project_name = "build"
              }
            }
            name = "Build"
          },
        ]
        trigger_push_file_path_exclude_list = []
        trigger_push_file_path_list         = []
      }
    }
  }

  assert {
    condition     = length(aws_codepipeline.this_pipeline["app"].trigger[0].git_configuration[0].push[0].file_paths) == 0
    error_message = "Empty file path lists must send no file_paths block."
  }
}

run "file_paths_filter_pushes" {
  command = plan

  variables {
    pipe_trigger_push_file_path_list_default = [".dockerignore", "api/app/**"]
  }

  assert {
    condition     = join(",", aws_codepipeline.this_pipeline["app"].trigger[0].git_configuration[0].push[0].file_paths[0].includes) == ".dockerignore,api/app/**"
    error_message = "The push trigger must include only the given file paths."
  }

  assert {
    condition     = join(",", aws_codepipeline.this_pipeline["app"].trigger[0].git_configuration[0].push[0].branches[0].includes) == "main"
    error_message = "The path filter must keep the branch filter."
  }
}

run "more_than_eight_file_paths_are_refused" {
  command = plan

  variables {
    pipe_trigger_push_file_path_list_default = ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
  }

  expect_failures = [var.pipe_trigger_push_file_path_list_default]
}

run "excluded_file_paths_start_no_pipeline" {
  command = plan

  variables {
    pipe_trigger_push_file_path_exclude_list_default = ["infrastructure/terraform/stack/*/*/config/**"]
  }

  assert {
    condition     = join(",", aws_codepipeline.this_pipeline["app"].trigger[0].git_configuration[0].push[0].file_paths[0].excludes) == "infrastructure/terraform/stack/*/*/config/**"
    error_message = "The push trigger must leave out only the given file paths."
  }

  assert {
    condition     = aws_codepipeline.this_pipeline["app"].trigger[0].git_configuration[0].push[0].file_paths[0].includes == null
    error_message = "Excluded file paths alone must not limit what is included."
  }
}

run "more_than_eight_excluded_file_paths_are_refused" {
  command = plan

  variables {
    pipe_trigger_push_file_path_exclude_list_default = ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
  }

  expect_failures = [var.pipe_trigger_push_file_path_exclude_list_default]
}
