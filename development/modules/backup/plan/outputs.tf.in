output "data" {
  value = local.output_data
}

output "rules" {
  description = "Configured AWS Backup rules by plan key."
  value       = { for key, plan in aws_backup_plan.this_plan : key => plan.rule }
}
