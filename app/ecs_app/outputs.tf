output "data" {
  value = local.output_data
  # Checks of each app's wait_for_old_tasks tasks
  precondition {
    condition = alltrue([
      for v in values(local.lx_map) : !v.wait_for_old_tasks_enabled || (
        v.deployment_uses_codedeploy &&
        v.deployment_style_use_blue_green &&
        length(v.container_definition_map) == 1 &&
        alltrue([for v_container in values(v.container_definition_map) : v_container.image == null]) &&
        v.image_build_enabled &&
        v.image_has_default
      )
    ])
    error_message = "wait_for_old_tasks needs a CodeDeploy blue/green app (one ELB target) with its own image build and a single container running the app's own image"
  }
}
