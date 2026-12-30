mock_provider "aws" {
  override_during = plan

  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
}

override_module {
  target  = module.repo_policy
  outputs = { data = { protected = {}, plain = {} } }
}

variables {
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "region"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = ""
    resource_name_suffix           = ""
    service_resource_access_action = {}
    tags                           = {}
  }
  repo_map = {
    protected = { protect_deployed_images = true }
    plain     = {}
  }
}

run "generic_default_keeps_version_and_other_tags" {
  command = plan

  assert {
    condition = (
      { for rule in jsondecode(aws_ecr_lifecycle_policy.this_lifecycle["plain"].policy).rules : rule.rulePriority => rule } == {
        1 = {
          rulePriority = 1
          selection = {
            tagStatus   = "untagged"
            countType   = "sinceImagePushed"
            countUnit   = "days"
            countNumber = 7
          }
          action = { type = "expire" }
        }
        5 = {
          rulePriority = 5
          selection = {
            tagStatus      = "tagged"
            tagPatternList = ["v_*"]
            countType      = "imageCountMoreThan"
            countNumber    = 90
          }
          action = { type = "expire" }
        }
        6 = {
          rulePriority = 6
          selection = {
            tagStatus      = "tagged"
            tagPatternList = ["*"]
            countType      = "imageCountMoreThan"
            countNumber    = 9
          }
          action = { type = "expire" }
        }
      }
    )
    error_message = "A repository without a supplied policy must use the full generic lifecycle policy."
  }
}

# deploy_release.py requires a priority-1 rule that keeps at least 1000 images tagged deployed-*.
run "deployed_images_come_first_and_every_other_rule_shifts_down" {
  command = plan

  assert {
    condition = one([
      for rule in jsondecode(aws_ecr_lifecycle_policy.this_lifecycle["protected"].policy).rules : rule
      if rule.rulePriority == 1
      ]) == {
      rulePriority = 1
      selection = {
        tagStatus      = "tagged"
        tagPatternList = ["deployed-*"]
        countType      = "imageCountMoreThan"
        countNumber    = 1000
      }
      action = { type = "expire" }
    }
    error_message = "A protected repository's first lifecycle rule must keep 1000 images tagged deployed-*."
  }

  assert {
    condition = (
      {
        for rule in jsondecode(aws_ecr_lifecycle_policy.this_lifecycle["protected"].policy).rules : rule.rulePriority => rule
        if rule.rulePriority != 1
        } == {
        for rule in jsondecode(aws_ecr_lifecycle_policy.this_lifecycle["plain"].policy).rules :
        rule.rulePriority + 1 => merge(rule, { rulePriority = rule.rulePriority + 1 })
      }
    )
    error_message = "A protected repository must preserve every other rule with its priority increased by one."
  }
}
