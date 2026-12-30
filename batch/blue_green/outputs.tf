output "data" {
  value = local.output_data
  precondition {
    condition     = alltrue([for k, v in local.compute_map : v.image_id != null && can(regex("^ami-[0-9a-f]+$", v.image_id))])
    error_message = "Every enabled slot needs a pinned AMI ID"
  }
  precondition {
    condition     = alltrue([for k, v in var.queue_map : v.instance_type != null])
    error_message = "Every queue needs an instance type"
  }
}
