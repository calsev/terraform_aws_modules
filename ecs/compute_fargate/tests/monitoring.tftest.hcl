mock_provider "aws" {
  override_during = plan
}

override_module {
  target  = module.log_group
  outputs = { data = { app_exec = { log_group_name = "test-app-exec" } } }
}

variables {
  compute_map = { app = {} }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "test-region-1"
    config_name                    = "test"
    env                            = "prd"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "test-"
    resource_name_suffix           = ""
    service_resource_access_action = {}
    tags                           = {}
  }
}

run "prd_fargate_enables_container_insights" {
  command = plan

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["app"].setting).value == "enabled"
    error_message = "The production Fargate cluster must enable Container Insights."
  }
}

run "prod_fargate_enables_container_insights" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "prod" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["app"].setting).value == "enabled"
    error_message = "The prod spelling must enable Container Insights on Fargate."
  }
}

run "stg_fargate_disables_container_insights" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "stg" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["app"].setting).value == "disabled"
    error_message = "A staging Fargate cluster must not enable Container Insights."
  }
}

run "dev_fargate_disables_container_insights" {
  command = plan

  variables {
    std_map = merge(var.std_map, { env = "dev" })
  }

  assert {
    condition     = one(aws_ecs_cluster.this_ecs_cluster["app"].setting).value == "disabled"
    error_message = "A development Fargate cluster must not enable Container Insights."
  }
}
