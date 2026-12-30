module "name_map" {
  source                          = "../../../name_map"
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_map                        = local.l0_map
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_regex_allow_list           = var.name_regex_allow_list
  name_suffix_default             = var.name_suffix_default
  std_map                         = var.std_map
}

locals {
  l0_map = {
    for k, v in var.schedule_map : k => v
  }
  l1_map = {
    for k, v in local.l0_map : k => merge(v, module.name_map.data[k], {
      action_after_completion     = v.action_after_completion == null ? var.schedule_action_after_completion_default : v.action_after_completion
      dead_letter_queue_enabled   = v.dead_letter_queue_enabled == null ? var.schedule_dead_letter_queue_enabled_default : v.dead_letter_queue_enabled
      description                 = v.description == null ? var.schedule_description_default : v.description
      end_date                    = v.end_date == null ? var.schedule_end_date_default : v.end_date
      flexible_window_minutes     = v.flexible_window_minutes == null ? var.schedule_flexible_window_minutes_default : v.flexible_window_minutes
      group_name                  = v.group_name == null ? var.schedule_group_name_default : v.group_name
      input                       = v.input == null ? var.schedule_input_default : v.input
      is_enabled                  = v.is_enabled == null ? var.schedule_is_enabled_default : v.is_enabled
      retry_attempts              = v.retry_attempts == null ? var.schedule_retry_attempts_default : v.retry_attempts
      retry_max_event_age_seconds = v.retry_max_event_age_seconds == null ? var.schedule_retry_max_event_age_seconds_default : v.retry_max_event_age_seconds
      schedule_expression         = v.schedule_expression == null ? var.schedule_expression_default : v.schedule_expression
      schedule_timezone           = v.schedule_timezone == null ? var.schedule_timezone_default : v.schedule_timezone
      start_date                  = v.start_date == null ? var.schedule_start_date_default : v.start_date
      target_arn                  = v.target_arn == null ? var.schedule_target_arn_default : v.target_arn
    })
  }
  lx_map = {
    for k, _ in local.l0_map : k => merge(local.l1_map[k])
  }
  output_data = {
    for k, v in local.lx_map : k => merge(
      {
        for k_attr, v_attr in v : k_attr => v_attr if !contains(["input"], k_attr)
      },
      {
        dead_letter_queue = module.dead_letter_queue.data[k]
        role              = module.schedule_role[k].data
        schedule_arn      = aws_scheduler_schedule.this_schedule[k].arn
      }
    )
  }
}
