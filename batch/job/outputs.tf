output "data" {
  description = "Job data: job_definition_arn_latest selects the latest active revision at submission; job_definition_arn_latest_rev identifies the active revision read during Terraform's run. job_definition_arn is obsolete and retained for compatibility."
  value       = local.output_data
  precondition {
    # The common environment plans all its stacks before applying the monitoring stack.
    # Other environments require the shared rules and targets before dropping their old
    # per-resource failure rules.
    condition = contains(["com", "common"], var.std_map.env) || alltrue([
      for family in ["batch_job", "codedeploy", "ecs_task"] :
      try(var.monitor_data.failure_alert[family].event_rule_arn != null && var.monitor_data.failure_alert[family].event_target_arn != null, false)
    ])
    error_message = "The ${var.std_map.env} failure alerts need the monitoring stack's shared rules and targets. Missing: ${join(", ", flatten([for family in ["batch_job", "codedeploy", "ecs_task"] : [for part in ["event_rule_arn", "event_target_arn"] : "${family}.${part}" if try(var.monitor_data.failure_alert[family][part], null) == null]]))}. Run again once the monitoring stack has created them."
  }
}
