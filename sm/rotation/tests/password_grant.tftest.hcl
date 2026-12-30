mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    override_during = plan
    defaults        = { json = "{}" }
  }
}

mock_provider "archive" {}

run "std_map" {
  command = plan

  module {
    source = "../../common"
  }

  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-west-2"
      env             = "dev"
    }
  }
}

run "rotation_lambda_can_generate_passwords" {
  command = plan

  variables {
    std_map = run.std_map.std_map
    iam_data = {
      iam_instance_profile_arn_ecs        = null
      iam_policy_arn_batch_submit_job     = null
      iam_policy_arn_ec2_associate_eip    = null
      iam_policy_arn_ec2_modify_attribute = null
      iam_policy_arn_ecr_get_token        = null
      iam_policy_arn_ecs_exec_ssm         = null
      iam_policy_arn_ecs_start_task       = null
      iam_policy_arn_ecs_task_execution   = null
      iam_policy_arn_lambda_vpc           = null
      iam_role_arn_backup_create          = null
      iam_role_arn_batch_service          = null
      iam_role_arn_batch_spot_fleet       = null
      iam_role_arn_ecs_task_execution     = null
      iam_role_arn_rds_monitor            = null
      key_pair_map                        = {}
    }
    monitor_data = {
      alert = {
        topic_map = {
          general_medium = {
            policy_map = {}
            topic_arn  = "arn:aws:sns:us-west-2:123456789012:test-alert"
          }
        }
      }
      ecs_ssm_param_map = {
        cpu = { name_effective = null, policy_map = {} }
        gpu = { name_effective = null, policy_map = {} }
      }
    }
    rotation_method_default        = "rotate_whole_string"
    rotation_schedule_days_default = 7
    rotation_map                   = { example = {} }
    secret_data_map = {
      example = {
        secret_id = "arn:aws:secretsmanager:us-west-2:123456789012:secret:example-AbCdEf"
        policy_map = {
          read_write = {
            iam_policy_doc = {
              Version = "2012-10-17"
              Statement = [{
                Action   = ["secretsmanager:GetSecretValue", "secretsmanager:PutSecretValue"]
                Effect   = "Allow"
                Resource = "arn:aws:secretsmanager:us-west-2:123456789012:secret:example-AbCdEf"
              }]
            }
          }
        }
      }
    }
  }

  assert {
    condition = anytrue(flatten([
      for policy in output.data["example"].rotation_lambda.role.role_policy_inline_doc_map : [
        for statement in try(policy.Statement, []) :
        statement.Effect == "Allow" && toset(flatten([statement.Action])) == toset(["secretsmanager:GetRandomPassword"]) && toset(flatten([statement.Resource])) == toset(["*"])
      ]
    ]))
    error_message = "The Lambda role must allow GetRandomPassword on * even when its scoped secret policy omits it."
  }

  assert {
    condition = anytrue(flatten([
      for policy in output.data["example"].rotation_lambda.role.role_policy_inline_doc_map : [
        for statement in try(policy.Statement, []) :
        statement.Effect == "Allow" && toset(flatten([statement.Action])) == toset(["secretsmanager:GetSecretValue", "secretsmanager:PutSecretValue"]) && toset(flatten([statement.Resource])) == toset(["arn:aws:secretsmanager:us-west-2:123456789012:secret:example-AbCdEf"])
      ]
    ]))
    error_message = "The Lambda role must retain access to its own secret."
  }
}
