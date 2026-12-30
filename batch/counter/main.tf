# Batch consumable resources (counters): a job holding units of a counter starts only
# while enough units are free, so the counter's total caps how many such jobs run at
# once. A job waiting for units stays RUNNABLE but does not hold up the jobs behind it
# in its queue. hashicorp/aws has no consumable-resource
# resource yet, so this comes from awscc.
resource "awscc_batch_consumable_resource" "this_counter" {
  for_each                 = local.lx_map
  consumable_resource_name = each.value.name_effective
  resource_type            = "REPLENISHABLE"
  tags                     = each.value.tags
  total_quantity           = each.value.total
}
