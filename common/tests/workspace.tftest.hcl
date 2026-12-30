# A workspace named for an environment is the stack itself: its resources keep the names
# and the tf.workspace tag they had before states were split by environment, whichever
# environment the module is for. Any other workspace is a copy, named and tagged apart.

mock_provider "aws" {
  override_during = plan
}

variables {
  std_var = {
    app             = "api_x"
    aws_region_name = "us-east-1"
    env             = "dev"
  }
}

run "default_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "default"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-usea1"
    error_message = "default workspace added a suffix: ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "default"
    error_message = "default workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

run "com_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "com"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-usea1"
    error_message = "com workspace added a suffix: ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "default"
    error_message = "com workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

run "own_environment_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "dev"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-usea1"
    error_message = "dev workspace added a suffix: ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.name_context == "api-x-dev-usea1"
    error_message = "dev workspace named ${output.std_map.name_context}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "default"
    error_message = "dev workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

# A module for one environment also runs in the other environments' workspaces (a stack's
# com-named module in its dev workspace, for example), and is the stack there too.
run "other_environment_workspaces_are_the_stack" {
  command = plan

  variables {
    workspace = "prd"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-usea1"
    error_message = "prd workspace added a suffix: ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "default"
    error_message = "prd workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

run "stg_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "stg"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-usea1"
    error_message = "stg workspace added a suffix: ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "default"
    error_message = "stg workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

run "other_workspace_is_a_copy" {
  command = plan

  variables {
    workspace = "feature_x"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-feature-x-usea1"
    error_message = "copy workspace suffix is ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.workspace_suffix == "-feature_x"
    error_message = "copy workspace_suffix is ${output.std_map.workspace_suffix}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "feature_x"
    error_message = "copy workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

# Without the variable, the module reads terraform.workspace, which is default in a test.
run "workspace_defaults_to_terraform_workspace" {
  command = plan

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-usea1"
    error_message = "unset workspace added a suffix: ${output.std_map.resource_name_suffix}"
  }
  assert {
    condition     = output.std_map.tags["tf.workspace"] == "default"
    error_message = "unset workspace tagged ${output.std_map.tags["tf.workspace"]}"
  }
}

run "staging_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "staging"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "A standard environment workspace must use the stack's names and tags."
  }
}

run "common_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "common"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "common workspace must use the stack's names and tags."
  }
}

run "develop_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "develop"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "develop workspace must use the stack's names and tags."
  }
}

run "development_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "development"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "development workspace must use the stack's names and tags."
  }
}

run "stage_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "stage"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "stage workspace must use the stack's names and tags."
  }
}

run "prod_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "prod"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "prod workspace must use the stack's names and tags."
  }
}

run "production_workspace_is_the_stack" {
  command = plan

  variables {
    workspace = "production"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "production workspace must use the stack's names and tags."
  }
}

run "nonstandard_own_environment_workspace_is_the_stack" {
  command = plan

  variables {
    std_var = {
      app             = "api_x"
      aws_region_name = "us-east-1"
      env             = "qa"
    }
    workspace = "qa"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-qa-usea1" && output.std_map.workspace_suffix == "" && output.std_map.tags["tf.workspace"] == "default"
    error_message = "A nonstandard environment in its own workspace must use the stack's names and tags."
  }
}

run "nonstandard_other_environment_workspace_is_a_copy" {
  command = plan

  variables {
    workspace = "qa"
  }

  assert {
    condition     = output.std_map.resource_name_suffix == "-dev-qa-usea1" && output.std_map.workspace_suffix == "-qa" && output.std_map.tags["tf.workspace"] == "qa"
    error_message = "A nonstandard workspace for a different environment must keep its copy suffix and tag."
  }
}

run "copy_workspace_can_have_an_environment_prefix" {
  command = plan

  variables {
    workspace = "dev-cal"
  }

  assert {
    condition     = output.std_map.workspace_suffix == "-dev-cal" && output.std_map.tags["tf.workspace"] == "dev-cal"
    error_message = "The copy must keep its workspace suffix and tag."
  }
}
