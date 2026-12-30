output "data" {
  value = local.output_data
}

# Let the ecs_app tests observe the planned cluster setting separately from stack data.
output "container_insights_setting_map" {
  value = {
    for k, cluster in aws_ecs_cluster.this_ecs_cluster : k => one([
      for setting in cluster.setting : setting.value if setting.name == "containerInsights"
    ])
  }
}
