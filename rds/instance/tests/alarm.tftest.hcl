# The storage_space, freeable_memory and database_connections thresholds are computed per
# instance where the alarm map leaves them null.
#
# A mocked provider always plans the configured allocated_storage, whatever the state or an
# override_resource says, so only the last two runs can tell the real allocated storage
# from the configured one. The first applies an instance at 100 GiB with the mocked
# provider; the second plans it at a configured 20 GiB with the real AWS provider, which
# keeps the allocated 100 GiB while storage autoscaling is on. The
# real provider makes no AWS call: it skips every credential, region and account check,
# and the plan does not refresh. These two runs stay last, so that no other run plans
# against their state.

mock_provider "aws" {}

provider "aws" {
  alias                       = "real"
  access_key                  = "test"
  region                      = var.std_map.aws_region_name
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
}

# The password secret's policies need the full access map of std_map; the alarms do not
override_module {
  target = module.password_secret
  outputs = {
    data       = { main = {} }
    secret_map = { main = "{\"password\":\"test\"}" }
  }
}

variables {
  iam_data = {
    iam_instance_profile_arn_ecs        = "arn:aws:iam::123456789012:instance-profile/ecs"
    iam_policy_arn_batch_submit_job     = "arn:aws:iam::123456789012:policy/batch"
    iam_policy_arn_ec2_associate_eip    = "arn:aws:iam::123456789012:policy/eip"
    iam_policy_arn_ec2_modify_attribute = "arn:aws:iam::123456789012:policy/ec2"
    iam_policy_arn_ecr_get_token        = "arn:aws:iam::123456789012:policy/ecr"
    iam_policy_arn_ecs_exec_ssm         = "arn:aws:iam::123456789012:policy/exec"
    iam_policy_arn_ecs_start_task       = "arn:aws:iam::123456789012:policy/start"
    iam_policy_arn_ecs_task_execution   = "arn:aws:iam::123456789012:policy/task"
    iam_policy_arn_lambda_vpc           = "arn:aws:iam::123456789012:policy/lambda"
    iam_role_arn_backup_create          = "arn:aws:iam::123456789012:role/backup"
    iam_role_arn_batch_service          = "arn:aws:iam::123456789012:role/batch"
    iam_role_arn_batch_spot_fleet       = "arn:aws:iam::123456789012:role/spot"
    iam_role_arn_ecs_task_execution     = "arn:aws:iam::123456789012:role/task"
    iam_role_arn_rds_monitor            = "arn:aws:iam::123456789012:role/rds-monitor"
    key_pair_map                        = {}
  }
  monitor_data = {
    alert = {
      topic_map = {
        general_medium = {
          policy_map = {}
          topic_arn  = "arn:aws:sns:us-east-1:123456789012:general-medium"
        }
      }
    }
    ecs_ssm_param_map = {
      cpu = {
        name_effective = "cpu"
        policy_map     = {}
      }
      gpu = {
        name_effective = "gpu"
        policy_map     = {}
      }
    }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "data-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
  subnet_group_map = {
    db = {
      name_effective  = "db"
      vpc_key         = "main"
      vpc_segment_key = "internal"
    }
  }
  vpc_data_map = {
    main = {
      name_simple = "main"
      security_group_id_map = {
        internal_postgres_in = "sg-postgres"
        world_all_out        = "sg-out"
      }
      segment_map = {
        internal = {
          route_public  = false
          subnet_id_map = { a = "subnet-a" }
          subnet_map = {
            a = { availability_zone_name = "us-east-1a" }
          }
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.0.0/16"
      vpc_id               = "vpc-main"
      vpc_ipv6_cidr_block  = null
    }
  }
}

run "omitted_class_uses_small" {
  command = plan
  variables {
    db_map = {
      main = {
        allocated_storage_gib = 100
        engine                = "postgres"
        subnet_group_key      = "db"
      }
    }
  }

  assert {
    condition     = aws_db_instance.this_db["main"].instance_class == "db.t4g.small"
    error_message = "An instance without a class must default to db.t4g.small."
  }
  assert {
    condition     = output.data["main"].alarm["freeable_memory"].statistic_threshold_value == 0.1 * 2 * 1024 * 1024 * 1024
    error_message = "freeable_memory must be 10% of the small class's 2 GiB (204.8 MiB)."
  }
  assert {
    condition     = output.data["main"].alarm["database_connections"].statistic_threshold_value == 181 * 0.8
    error_message = "database_connections must be 80% of the small class's 181 connections (144.8)."
  }
  assert {
    condition     = output.data["main"].alarm["storage_space"].statistic_threshold_value == 10 * 1024 * 1024 * 1024
    error_message = "storage_space must be 10% of 100 GiB of allocated storage."
  }
  assert {
    condition     = output.data["main"].alarm_map["storage_space"].statistic_threshold_value == 10 * 1024 * 1024 * 1024
    error_message = "The output alarm map must carry the computed threshold."
  }
  assert {
    condition     = keys(output.data["main"].alarm) == ["cpu_utilization", "database_connections", "disk_queue", "freeable_memory", "replication_slot_lag", "storage_space", "transaction_id_age"]
    error_message = "The default alarms must be the seven of the task, without read_iops and write_iops."
  }
  assert {
    condition = alltrue([
      for k, v in output.data["main"].alarm : v.alarm_datapoints_to_trigger == v.statistic_evaluation_period_count
    ])
    error_message = "Every default alarm must need all of its evaluation periods to breach."
  }
  assert {
    condition = (
      output.data["main"].alarm["freeable_memory"].alarm_datapoints_to_trigger == 3 &&
      output.data["main"].alarm["cpu_utilization"].alarm_datapoints_to_trigger == 2 &&
      output.data["main"].alarm["disk_queue"].alarm_datapoints_to_trigger == 2
    )
    error_message = "freeable_memory must need 3 datapoints, cpu_utilization and disk_queue 2."
  }
  assert {
    condition = alltrue([
      for k, want in {
        cpu_utilization      = ["Average", 2]
        database_connections = ["Maximum", 1]
        disk_queue           = ["Average", 2]
        freeable_memory      = ["Average", 3]
        replication_slot_lag = ["Maximum", 3]
        storage_space        = ["Minimum", 1]
        transaction_id_age   = ["Maximum", 1]
        } : (
        output.data["main"].alarm[k].statistic_for_metric == want[0] &&
        output.data["main"].alarm[k].statistic_evaluation_period_count == want[1] &&
        output.data["main"].alarm[k].statistic_evaluation_period_seconds == 300
      )
    ])
    error_message = "Every default alarm must keep its statistic and evaluation periods of 300 seconds: Average over 2 for cpu_utilization and disk_queue, Average over 3 for freeable_memory, Maximum over 3 for replication_slot_lag, Maximum over 1 for database_connections and transaction_id_age, and Minimum over 1 for storage_space, so that a drop in free space shorter than five minutes still alarms."
  }
}

run "medium_class_and_storage_floor" {
  command = plan
  variables {
    db_map = {
      main = {
        engine           = "postgres"
        instance_class   = "db.t4g.medium"
        subnet_group_key = "db"
      }
    }
  }

  assert {
    condition     = output.data["main"].alarm["freeable_memory"].statistic_threshold_value == 0.1 * 4 * 1024 * 1024 * 1024 && output.data["main"].alarm["database_connections"].statistic_threshold_value == 400 * 0.8
    error_message = "A medium instance must get 409.6 MiB and 320 connections."
  }
  assert {
    condition     = output.data["main"].alarm["storage_space"].statistic_threshold_value == 3 * 1024 * 1024 * 1024
    error_message = "storage_space on a 20 GiB disk must be the 3 GiB floor."
  }
}

run "unknown_class_fails" {
  command = plan
  variables {
    db_map = {
      main = {
        engine           = "postgres"
        instance_class   = "db.r6g.large"
        subnet_group_key = "db"
      }
    }
  }
  expect_failures = [var.db_map]
}

run "caller_threshold_wins" {
  command = plan
  variables {
    db_map = {
      main = {
        alarm_map = {
          database_connections = {
            alarm_description         = "Connections for %s"
            alarm_name                = "Connections for %s"
            metric_name               = "DatabaseConnections"
            metric_namespace          = "AWS/RDS"
            statistic_threshold_value = 50
          }
          freeable_memory = {
            alarm_description             = "Memory for %s"
            alarm_name                    = "Memory for %s"
            metric_name                   = "FreeableMemory"
            metric_namespace              = "AWS/RDS"
            statistic_comparison_operator = "LessThanThreshold"
            statistic_threshold_value     = 123
          }
          storage_space = {
            alarm_description             = "Storage for %s"
            alarm_name                    = "Storage for %s"
            metric_name                   = "FreeStorageSpace"
            metric_namespace              = "AWS/RDS"
            statistic_comparison_operator = "LessThanThreshold"
            statistic_threshold_value     = 456
          }
        }
        engine           = "postgres"
        subnet_group_key = "db"
      }
    }
  }

  assert {
    condition     = output.data["main"].alarm["database_connections"].statistic_threshold_value == 50 && output.data["main"].alarm["freeable_memory"].statistic_threshold_value == 123 && output.data["main"].alarm["storage_space"].statistic_threshold_value == 456
    error_message = "A threshold the caller sets must win over the computed one."
  }
}

run "uncreated_instance_uses_configured_storage" {
  command = plan
  override_module {
    target = module.password_secret
    outputs = {
      data       = { large = {}, small = {} }
      secret_map = { large = "{\"password\":\"test\"}", small = "{\"password\":\"test\"}" }
    }
  }
  variables {
    db_map = {
      large = {
        allocated_storage_gib = 50
        create_instance       = false
        engine                = "postgres"
        subnet_group_key      = "db"
      }
      small = {
        allocated_storage_gib = 25
        create_instance       = false
        engine                = "postgres"
        subnet_group_key      = "db"
      }
    }
  }

  assert {
    condition     = length(module.alarm.data) == 0 && length(output.data["large"].alarm) == 0 && length(output.data["small"].alarm) == 0
    error_message = "Instances that the module does not create must not produce alarms."
  }
  assert {
    condition     = output.data["large"].alarm_map["storage_space"].statistic_threshold_value == 5 * 1024 * 1024 * 1024
    error_message = "An instance the module does not create must take 10% of its configured 50 GiB."
  }
  assert {
    condition     = output.data["small"].alarm_map["storage_space"].statistic_threshold_value == 3 * 1024 * 1024 * 1024
    error_message = "An instance the module does not create must take the 3 GiB floor over 10% of 25 GiB."
  }
}

run "autoscaled_storage_apply" {
  command = apply
  variables {
    db_map = {
      main = {
        allocated_storage_gib     = 100
        allocated_storage_max_gib = 200
        engine                    = "postgres"
        subnet_group_key          = "db"
      }
    }
  }
}

run "autoscaled_storage_uses_real_size" {
  command = plan
  providers = {
    aws = aws.real
  }
  plan_options {
    refresh = false
  }
  variables {
    db_map = {
      main = {
        allocated_storage_gib     = 20
        allocated_storage_max_gib = 200
        engine                    = "postgres"
        subnet_group_key          = "db"
      }
    }
  }

  assert {
    condition     = aws_db_instance.this_db["main"].allocated_storage == 100
    error_message = "The real provider must keep the allocated 100 GiB while storage autoscaling is on."
  }
  assert {
    condition     = output.data["main"].alarm["storage_space"].statistic_threshold_value == 10737418240
    error_message = "storage_space must be 10% of the real 100 GiB, not of the configured 20 GiB."
  }
}
