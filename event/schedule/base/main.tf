# EventBridge Scheduler schedules. Use this instead of event/trigger/base when a
# schedule needs what EventBridge rules lack: a time zone, a one-time at() schedule,
# a flexible time window, or start and end dates.

module "dead_letter_queue" {
  source                          = "../../../sqs/dead_letter_queue"
  monitor_data                    = var.monitor_data
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_suffix_default             = var.name_suffix_default
  queue_map                       = local.lx_map
  std_map                         = var.std_map
}

resource "aws_scheduler_schedule" "this_schedule" {
  for_each                = local.lx_map
  action_after_completion = each.value.action_after_completion
  description             = each.value.description
  end_date                = each.value.end_date
  flexible_time_window {
    maximum_window_in_minutes = each.value.flexible_window_minutes
    mode                      = each.value.flexible_window_minutes == null ? "OFF" : "FLEXIBLE"
  }
  group_name                   = each.value.group_name
  name                         = each.value.name_effective
  schedule_expression          = each.value.schedule_expression
  schedule_expression_timezone = each.value.schedule_timezone
  start_date                   = each.value.start_date
  state                        = each.value.is_enabled ? "ENABLED" : "DISABLED"
  target {
    arn = each.value.target_arn
    dynamic "dead_letter_config" {
      for_each = each.value.dead_letter_queue_enabled ? { this = {} } : {}
      content {
        arn = module.dead_letter_queue.data[each.key].queue_arn
      }
    }
    input = each.value.input
    dynamic "retry_policy" {
      for_each = each.value.retry_attempts == null ? {} : { this = {} }
      content {
        maximum_event_age_in_seconds = each.value.retry_max_event_age_seconds
        maximum_retry_attempts       = each.value.retry_attempts
      }
    }
    role_arn = module.schedule_role[each.key].data.iam_role_arn
  }
}
