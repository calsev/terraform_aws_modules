resource "aws_batch_job_queue" "this_job_queue" {
  for_each = local.lx_map
  compute_environment_order {
    compute_environment = each.value.compute_environment_arn
    order               = 1
  }
  name     = each.value.name_effective
  priority = 1
  state    = "ENABLED"
  tags     = each.value.tags
}
