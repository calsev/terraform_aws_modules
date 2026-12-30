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
            Publish = {
              category                         = "Build"
              configuration_build_project_name = "publish"
              run_order                        = 10
            }
            TestAmd = {
              category                         = "Build"
              configuration_build_project_name = "test-amd"
              run_order                        = 2
            }
            TestArm = {
              category                         = "Build"
              configuration_build_project_name = "test-arm"
              run_order                        = 2
            }
          }
          name = "Build"
        },
        {
          action_map = {
            Apply = {
              category            = "Approval"
              configuration       = { CustomData = "Waits" }
              run_order           = 2
              input_artifact_list = []
              owner               = "AWS"
              provider            = "Manual"
              version             = "1"
            }
          }
          name = "Terraform"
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

run "an_approval_takes_no_namespace" {
  command = plan

  assert {
    condition     = aws_codepipeline.this_pipeline["app"].stage[1].action[0].run_order == 1 && aws_codepipeline.this_pipeline["app"].stage[2].action[0].run_order == 2
    error_message = "Only an action with an explicit order should wait for earlier actions in its stage."
  }

  assert {
    condition     = aws_codepipeline.this_pipeline["app"].stage[2].action[0].namespace == null
    error_message = "An approval produces no variables, so it must have no namespace."
  }

  assert {
    condition     = aws_codepipeline.this_pipeline["app"].stage[2].action[0].category == "Approval" && aws_codepipeline.this_pipeline["app"].stage[2].action[0].provider == "Manual"
    error_message = "The approval must keep its category and provider."
  }

  assert {
    condition     = length(aws_codepipeline.this_pipeline["app"].stage[2].action[0].input_artifacts) == 0
    error_message = "An approval must take no artifact."
  }

  assert {
    condition     = aws_codepipeline.this_pipeline["app"].stage[2].action[0].configuration["CustomData"] == "Waits"
    error_message = "The approval must keep its configuration."
  }

  assert {
    condition     = aws_codepipeline.this_pipeline["app"].stage[1].action[0].namespace == "BuildBuild"
    error_message = "Every other action must keep the StageNameActionKey namespace."
  }
}

run "actions_follow_numeric_run_order_then_name" {
  command = plan

  assert {
    condition = [
      for action in aws_codepipeline.this_pipeline["app"].stage[1].action : [action.name, action.run_order]
    ] == [["Build", 1], ["TestAmd", 2], ["TestArm", 2], ["Publish", 10]]
    error_message = "Actions must appear in numeric run order, with parallel actions sorted by name."
  }
}
