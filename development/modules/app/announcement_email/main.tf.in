# The SES side of customer announcements (common/tool/docs/announcements.md): for each
# environment, a configuration set whose sending events go through an encrypted SNS topic to
# that environment's queue, and one sender identity they share. The topic and queue policies
# name their source by an ARN built from its name, since the source needs them first.

module "key" {
  source   = "../../kms/key"
  for_each = local.env_map
  key_map = {
    (local.name_key) = {
      allow_cloudtrail  = false
      allow_cognito     = false
      ses_sns_topic_arn = each.value.arn_map.topic
    }
  }
  policy_access_list_default = []
  std_map                    = each.value.std_map
}

module "queue" {
  source       = "../../sqs/queue"
  for_each     = local.env_map
  monitor_data = var.monitor_data
  queue_map = {
    (local.name_key) = {
      iam_policy_json         = each.value.queue_policy_json_map["queue"]
      message_retention_hours = var.message_retention_hours
      policy_access_list      = ["pull"] # For the event intake
      redrive_policy_json = jsonencode({
        deadLetterTargetArn = module.dead_letter_queue[each.key].data[local.name_key_dead_letter].queue_arn
        maxReceiveCount     = var.message_max_receive_count
      })
    }
  }
  queue_is_fifo_default = false # SES does not publish to FIFO topics
  std_map               = each.value.std_map
}

module "dead_letter_queue" {
  source       = "../../sqs/queue"
  for_each     = local.env_map
  monitor_data = var.monitor_data
  queue_map = {
    (local.name_key_dead_letter) = {
      # The module's default alarm waits until a message is an hour old
      alarm_map = {
        (local.name_key_alarm) = {
          alarm_action_enabled                = false # The alert topic refuses CloudWatch: see dead_letter_alert
          alarm_description                   = "An announcement email event could not be delivered or processed: queue %s"
          alarm_name                          = "Messages in %s"
          metric_name                         = "ApproximateNumberOfMessagesVisible"
          metric_namespace                    = "AWS/SQS"
          statistic_comparison_operator       = "GreaterThanThreshold"
          statistic_evaluation_period_count   = 1
          statistic_evaluation_period_seconds = 300
          statistic_for_metric                = "Maximum"
          statistic_threshold_value           = 0
        }
      }
      iam_policy_json         = each.value.queue_policy_json_map["dead_letter_queue"]
      message_retention_hours = var.dead_letter_message_retention_hours
      policy_access_list      = []
    }
  }
  queue_is_fifo_default = false
  std_map               = each.value.std_map
}

# The alert topics let EventBridge publish, and not CloudWatch alarms
module "dead_letter_alert" {
  source   = "../../event/alert"
  for_each = local.env_map
  alert_map = {
    (local.name_key_dead_letter) = {
      alert_event_pattern_json = jsonencode({
        detail = {
          alarmName = [local.dead_letter_alarm_name_map[each.key]]
          state     = { value = ["ALARM"] }
        }
        detail-type = ["CloudWatch Alarm State Change"]
        source      = ["aws.cloudwatch"]
      })
      alert_target_path_map = {
        alarm_name      = "$.detail.alarmName"
        aws_region_name = "$.region"
      }
      # jsonencode escapes the angle brackets
      alert_target_template = replace(replace(<<-EOT
      {
        "Message": "An announcement email event could not be delivered or processed",
        "Queue": "${module.dead_letter_queue[each.key].data[local.name_key_dead_letter].name_effective}",
        "URL": "https://<aws_region_name>.console.aws.amazon.com/cloudwatch/home?region=<aws_region_name>#alarmsV2:alarm/<alarm_name>"
      }
      EOT
      , "\r\n", "\n"), "\r", "\n")
    }
  }
  monitor_data = var.monitor_data
  std_map      = each.value.std_map
}

module "topic" {
  source                     = "../../sns/topic"
  for_each                   = local.env_map
  policy_access_list_default = []
  subscription_map = {
    (local.name_key) = {
      dead_letter_queue_arn = module.dead_letter_queue[each.key].data[local.name_key_dead_letter].queue_arn
      endpoint              = module.queue[each.key].data[local.name_key].queue_arn
      protocol              = "sqs"
      raw_message_delivery  = true
    }
  }
  topic_map = {
    (local.name_key) = {
      allow_events               = false
      kms_key                    = module.key[each.key].data[local.name_key].key_arn
      ses_configuration_set_name = each.value.name_effective
    }
  }
  std_map = each.value.std_map
}

module "configuration_set" {
  source                     = "../../ses/configuration_set"
  for_each                   = local.env_map
  config_ip_pool_key_default = var.ip_pool_key
  config_map = {
    (local.name_key) = {
      destination_map = {
        announcement_events = {
          # No SUBSCRIPTION, and no OPEN or CLICK, which would track recipients
          matching_event_type_list = ["BOUNCE", "COMPLAINT", "DELIVERY", "DELIVERY_DELAY", "REJECT", "RENDERING_FAILURE", "SEND"]
          sns_topic_arn            = module.topic[each.key].data.topic_map[local.name_key].topic_arn
        }
      }
    }
  }
  ip_pool_data_map = var.ip_pool_data_map
  std_map          = each.value.std_map
  # The key policy that lets SES publish is a resource of its own, which the topic does not
  # wait for
  depends_on = [module.key]
}

# No default configuration set: a send names its environment's. SES still emails the bounce
# and complaint reports of a send that names none, although forwarding is disabled.
module "sender" {
  source = "../../ses/email_identity"
  domain_map = {
    (var.sender_address) = {
      email_forwarding_enabled = false
    }
  }
  std_map = var.std_map
}
