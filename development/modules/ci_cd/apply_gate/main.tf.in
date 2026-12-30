# The Terraform gate holds a staging or production deploy until its workspace's
# Terraform run finishes for the deploy's commit or a later one. The Terraform
# coordinator's apply_gate function approves it. While a workspace's pipeline only
# plans, any result opens the gate. Once it applies, only a success does. Approving
# by hand overrides the gate.
#
# The stage goes before the first stage that writes anything outside its own execution,
# not just before the service deploy. An image pipeline's goes before ImageBuild: the
# per-arch tags it pushes are the env's, which ImageManifest reads to move the env's tag
# that ECS tasks and Batch jobs run, and in SUPERSEDED mode a later execution builds as
# soon as this one leaves ImageBuild, so a gate after it would let a later build replace
# the images this deploy publishes. A stage that writes only its own output artifact,
# such as a site build, may run before the gate.
locals {
  gate_enabled = startswith(var.std_map.env, "st") || startswith(var.std_map.env, "pr")
  output_data = {
    action_name  = local.action_name
    gate_enabled = local.gate_enabled
    stage_list = local.gate_enabled ? [
      {
        action_map = {
          (local.action_name) = {
            category = "Approval"
            configuration = {
              # Shown with the approval in the console
              CustomData = "Waits for the ${var.std_map.env} Terraform run (stack inf/tf_apply) at this commit or a later one, and opens when it finishes. Approve by hand to deploy without it."
            }
            # An approval takes no artifact
            input_artifact_list = []
            owner               = "AWS"
            provider            = "Manual"
            version             = "1"
          }
        }
        name = local.stage_name
      },
    ] : []
    stage_name = local.stage_name
  }
  action_name = "Apply"
  stage_name  = "Terraform"
}
