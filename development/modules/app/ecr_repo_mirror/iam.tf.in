module "ecr_mirror_policy" {
  source                     = "../../iam/policy/identity/ecr"
  policy_access_list_default = ["read_write"]
  policy_map = {
    ecr_mirror = {
      repo_name = "*"
    }
  }
  std_map = var.std_map
}

data "aws_iam_policy_document" "trigger_pass_task_role" {
  statement {
    actions   = ["iam:PassRole"]
    resources = [module.ecr_mirror_task.data[var.task_name].role.iam_role_arn]
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }
}
