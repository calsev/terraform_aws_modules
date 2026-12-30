run "stg_deploys_wait_for_their_terraform_run" {
  command = plan

  variables {
    std_map = { env = "stg" }
  }

  assert {
    condition     = output.data.gate_enabled && length(output.data.stage_list) == 1 && output.data.stage_list[0].name == "Terraform"
    error_message = "A stg deploy pipeline must hold the Terraform stage."
  }

  assert {
    condition     = output.data.stage_list[0].action_map["Apply"].category == "Approval" && output.data.stage_list[0].action_map["Apply"].provider == "Manual"
    error_message = "The gate must be a manual approval, which the apply_gate function or a person approves."
  }

  assert {
    condition     = length(output.data.stage_list[0].action_map["Apply"].input_artifact_list) == 0
    error_message = "An approval takes no artifact."
  }
}

run "prd_deploys_wait_for_their_terraform_run" {
  command = plan

  variables {
    std_map = { env = "prd" }
  }

  assert {
    condition     = output.data.gate_enabled && length(output.data.stage_list) == 1
    error_message = "A prd deploy pipeline must hold the Terraform stage."
  }
}

run "dev_deploys_do_not_wait" {
  command = plan

  variables {
    std_map = { env = "dev" }
  }

  assert {
    condition     = !output.data.gate_enabled && length(output.data.stage_list) == 0
    error_message = "A dev deploy pipeline must not wait for a Terraform run."
  }
}

run "com_pipelines_do_not_wait" {
  command = plan

  variables {
    std_map = { env = "com" }
  }

  assert {
    condition     = !output.data.gate_enabled && length(output.data.stage_list) == 0
    error_message = "A com pipeline must not wait for a Terraform run."
  }
}

run "staging_deploys_wait_for_their_terraform_run" {
  command = plan

  variables {
    std_map = { env = "staging" }
  }

  assert {
    condition     = output.data.gate_enabled && length(output.data.stage_list) == 1
    error_message = "The staging spelling must hold the Terraform stage."
  }
}

run "prod_deploys_wait_for_their_terraform_run" {
  command = plan

  variables {
    std_map = { env = "prod" }
  }

  assert {
    condition     = output.data.gate_enabled && length(output.data.stage_list) == 1
    error_message = "The prod spelling must hold the Terraform stage."
  }
}

run "development_deploys_do_not_wait" {
  command = plan

  variables {
    std_map = { env = "development" }
  }

  assert {
    condition     = !output.data.gate_enabled && length(output.data.stage_list) == 0
    error_message = "The development spelling must leave the gate empty."
  }
}
