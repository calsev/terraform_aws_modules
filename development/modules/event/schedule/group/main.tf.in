# EventBridge Scheduler schedule groups, for schedules an application creates at run
# time (such as a one-time at() schedule per record). Terraform-managed schedules use
# event/schedule/base.

resource "aws_scheduler_schedule_group" "this_group" {
  for_each = local.lx_map
  name     = each.value.name_effective
  tags     = each.value.tags
}
