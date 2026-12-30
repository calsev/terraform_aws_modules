mock_provider "aws" {}

override_module {
  target = module.policy
  outputs = {
    data = {}
  }
}

variables {
  monitor_data = {
    ecs_ssm_param_map = null
    alert = {
      topic_map = {
        general_medium = {
          policy_map = {}
          topic_arn  = "arn:aws:sns:xx-test-1:123456789012:general-medium"
        }
      }
    }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = null
    config_name                    = "test"
    env                            = "com"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "data-test-"
    resource_name_suffix           = "-com"
    service_resource_access_action = {}
    tags                           = {}
  }
  table_attribute_map_default = { id = "S" }
  table_create_policy_default = false
  table_hash_key_default      = "id"
}

run "capacity_alarms_follow_each_tables_billing_mode" {
  command = plan
  variables {
    table_map = {
      on_demand = {}
      provisioned = {
        billing_mode   = "PROVISIONED"
        read_capacity  = 1
        write_capacity = 1
      }
      custom = {
        alarm_map = {
          throttled_reads = {
            alarm_description         = "Throttled reads for %s"
            alarm_name                = "Throttled reads for %s"
            metric_name               = "ReadThrottleEvents"
            metric_namespace          = "AWS/DynamoDB"
            statistic_threshold_value = 1
          }
        }
      }
    }
  }

  assert {
    condition     = length(output.data["on_demand"].alarm) == 0
    error_message = "An on-demand table must get no default capacity alarms."
  }
  assert {
    condition = tomap({
      for name, alarm in output.data["provisioned"].alarm : name => alarm.metric_name
      }) == tomap({
      read_iops  = "ConsumedReadCapacityUnits"
      write_iops = "ConsumedWriteCapacityUnits"
    })
    error_message = "A provisioned table must keep both default capacity alarms."
  }
  assert {
    condition = tomap({
      for name, alarm in output.data["custom"].alarm : name => alarm.metric_name
    }) == tomap({ throttled_reads = "ReadThrottleEvents" })
    error_message = "An on-demand table with an explicit alarm map must get exactly its configured alarms."
  }
}

run "capacity_alarms_follow_the_inherited_billing_mode" {
  command = plan
  variables {
    table_billing_mode_default = "PROVISIONED"
    table_map = {
      inherited = {
        read_capacity  = 1
        write_capacity = 1
      }
      no_alarms = {
        alarm_map      = {}
        read_capacity  = 1
        write_capacity = 1
      }
      on_demand = {
        billing_mode = "PAY_PER_REQUEST"
      }
    }
  }

  assert {
    condition     = toset(keys(output.data["inherited"].alarm)) == toset(["read_iops", "write_iops"])
    error_message = "A table that inherits provisioned billing must get both default capacity alarms."
  }
  assert {
    condition     = length(output.data["no_alarms"].alarm) == 0
    error_message = "An explicitly empty alarm map must suppress default alarms on provisioned tables."
  }
  assert {
    condition     = length(output.data["on_demand"].alarm) == 0
    error_message = "Explicit on-demand billing must suppress default capacity alarms even with a provisioned module default."
  }
}
