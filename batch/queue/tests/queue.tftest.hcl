mock_provider "aws" {
  override_during = plan
  mock_resource "aws_batch_job_queue" {
    defaults = {
      arn = "arn:aws:batch:us-east-1:123456789012:job-queue/test"
    }
  }
}

variables {
  queue_map = {
    default = {
      compute_environment_arn = "arn:aws:batch:us-east-1:123456789012:compute-environment/shared"
    }
  }
  iam_data = {
    iam_instance_profile_arn_ecs        = "arn:aws:iam::123456789012:instance-profile/ecs"
    iam_policy_arn_batch_submit_job     = "unused"
    iam_policy_arn_ec2_associate_eip    = "unused"
    iam_policy_arn_ec2_modify_attribute = "unused"
    iam_policy_arn_ecr_get_token        = "unused"
    iam_policy_arn_ecs_exec_ssm         = "unused"
    iam_policy_arn_ecs_start_task       = "unused"
    iam_policy_arn_ecs_task_execution   = "unused"
    iam_policy_arn_lambda_vpc           = "unused"
    iam_role_arn_backup_create          = "unused"
    iam_role_arn_batch_service          = "arn:aws:iam::123456789012:role/batch"
    iam_role_arn_batch_spot_fleet       = "unused"
    iam_role_arn_ecs_task_execution     = "unused"
    iam_role_arn_rds_monitor            = "unused"
    key_pair_map                        = {}
  }
  monitor_data = {
    alert = { topic_map = {} }
    ecs_ssm_param_map = {
      cpu = { policy_map = {}, name_effective = "unused" }
      gpu = { policy_map = {}, name_effective = "unused" }
    }
  }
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

run "queue_targets_the_given_ce" {
  command = plan

  assert {
    condition     = aws_batch_job_queue.this_job_queue["default"].compute_environment_order[0].compute_environment == "arn:aws:batch:us-east-1:123456789012:compute-environment/shared"
    error_message = "The queue must send jobs to the given CE."
  }
  assert {
    condition     = aws_batch_job_queue.this_job_queue["default"].priority == 1 && aws_batch_job_queue.this_job_queue["default"].state == "ENABLED"
    error_message = "The queue must be enabled with priority 1, as compute module queues are."
  }
  # Same name as modules/batch/compute gives the queue of the same key and std_map,
  # so a queue moved here from that module keeps its name and ARN.
  assert {
    condition     = aws_batch_job_queue.this_job_queue["default"].name == "app-test-default-dev-usea1"
    error_message = "The queue must be named by the name map."
  }
  assert {
    condition     = output.data["default"].batch_job_queue_arn == "arn:aws:batch:us-east-1:123456789012:job-queue/test"
    error_message = "The queue ARN must be exported."
  }
}
