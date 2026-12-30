# The CloudWatch agent publishes every metric the ECS operations dashboard reads
# (modules/ecs/dashboard), and not diskio_io_time or netstat_tcp_established, which nothing
# reads (infrastructure/doc/COST.md, "CloudWatch agent metrics"). The agent names a metric
# <plugin>_<measurement>, unless the measurement already starts with the plugin's name.

mock_provider "aws" {}

# The parameters' IAM policies need the real std_map access actions, and are not under test
override_module {
  target = module.ssm_param_cw_config
  outputs = {
    data = {
      cloudwatch_agent_config_ecs_cpu = {}
      cloudwatch_agent_config_ecs_gpu = {}
    }
  }
}

variables {
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "inf-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
  dashboard_metric_list = [
    "mem_used_percent",
    "swap_used_percent",
    "disk_used_percent",
    "diskio_iops_in_progress",
    "netstat_tcp_time_wait",
  ]
  dashboard_gpu_metric_list = [
    "nvidia_gpu_utilization_gpu",
    "nvidia_gpu_utilization_memory",
    "nvidia_gpu_memory_used",
    "nvidia_gpu_memory_free",
  ]
  dropped_metric_list = [
    "diskio_io_time",
    "netstat_tcp_established",
  ]
}

run "agent_config" {
  command = plan
}

# A run's variables can read an earlier run's outputs, not its own
run "agent_publishes_the_dashboard_metrics_and_not_the_dropped_ones" {
  command = plan

  variables {
    published_cpu_list = flatten([
      for k_plugin, v_plugin in run.agent_config.data.cw_config.cpu.metrics.metrics_collected : [
        for measurement in lookup(v_plugin, "measurement", []) :
        startswith(measurement, "${k_plugin}_") ? measurement : "${k_plugin}_${measurement}"
      ]
    ])
    published_gpu_list = flatten([
      for k_plugin, v_plugin in run.agent_config.data.cw_config.gpu.metrics.metrics_collected : [
        for measurement in lookup(v_plugin, "measurement", []) :
        startswith(measurement, "${k_plugin}_") ? measurement : "${k_plugin}_${measurement}"
      ]
    ])
  }

  assert {
    condition     = length(setsubtract(var.dashboard_metric_list, var.published_cpu_list)) == 0
    error_message = "The CPU agent config must publish every metric the operations dashboard reads."
  }
  assert {
    condition     = length(setsubtract(concat(var.dashboard_metric_list, var.dashboard_gpu_metric_list), var.published_gpu_list)) == 0
    error_message = "The GPU agent config must publish every metric the operations dashboard reads."
  }
  assert {
    condition     = length(setintersection(var.dropped_metric_list, concat(var.published_cpu_list, var.published_gpu_list))) == 0
    error_message = "The agent must not publish diskio_io_time or netstat_tcp_established: nothing reads them."
  }
}
