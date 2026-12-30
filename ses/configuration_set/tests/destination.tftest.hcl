mock_provider "aws" {
  override_during = plan
}

variables {
  config_ip_pool_key_default = "default"
  ip_pool_data_map = {
    default = { name_effective = "test-default-com-usea1" }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "com"
    iam_partition                  = "aws"
    name_replace_regex             = "/[_./$]/"
    resource_name_prefix           = "test-"
    resource_name_suffix           = "-com-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
}

# As a mail stack declares its transactional default
run "a_set_without_destinations_keeps_the_cloudwatch_default" {
  command = plan
  variables {
    config_map = { default = {} }
  }
  assert {
    condition     = keys(aws_sesv2_configuration_set_event_destination.destination) == ["default_all_events"]
    error_message = "The set must have the default destination alone."
  }
  assert {
    condition = jsonencode([
      for d in aws_sesv2_configuration_set_event_destination.destination["default_all_events"].event_destination : [
        d.enabled, sort(d.matching_event_types), length(d.sns_destination),
        [for c in d.cloud_watch_destination : [for m in c.dimension_configuration : [m.default_dimension_value, m.dimension_name, m.dimension_value_source]]],
      ]
      ]) == jsonencode([[
        true, ["BOUNCE", "COMPLAINT", "DELIVERY", "DELIVERY_DELAY", "REJECT", "RENDERING_FAILURE", "SEND", "SUBSCRIPTION"], 0,
        [[["MISSING", "Header", "EMAIL_HEADER"]]],
    ]])
    error_message = "The default destination must stay CloudWatch with its dimension and event types."
  }
  assert {
    condition     = !contains(keys(output.data["default"].destination_map["all_events"]), "sns_topic_arn")
    error_message = "The exported CloudWatch destination must omit sns_topic_arn."
  }
}

run "an_sns_destination_replaces_cloudwatch" {
  command = plan
  variables {
    config_map = {
      announcement = {
        destination_map = {
          events = {
            matching_event_type_list = ["BOUNCE", "SEND"]
            sns_topic_arn            = "arn:aws:sns:us-east-1:123456789012:events"
          }
        }
      }
    }
  }
  assert {
    condition = jsonencode([
      for d in aws_sesv2_configuration_set_event_destination.destination["announcement_events"].event_destination : [
        d.enabled, sort(d.matching_event_types), [for t in d.sns_destination : t.topic_arn],
        length(d.cloud_watch_destination), length(d.event_bridge_destination),
      ]
    ]) == jsonencode([[true, ["BOUNCE", "SEND"], ["arn:aws:sns:us-east-1:123456789012:events"], 0, 0]])
    error_message = "The destination must publish its events to the topic, and to nothing else."
  }
}

run "a_destination_with_no_target_is_refused" {
  command = plan
  variables {
    config_map = {
      announcement = {
        destination_map = {
          events = { matching_event_type_list = ["SEND"] }
        }
      }
    }
  }
  expect_failures = [var.config_map]
}
