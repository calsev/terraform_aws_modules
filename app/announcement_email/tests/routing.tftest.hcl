# Plans dev, stg and prd together and follows each environment's events: configuration set,
# topic, queue, dead-letter queue. The real AWS provider renders the policies and makes no
# call: it skips every credential, region and account check, and nothing is applied.
# override_resource gives the ARNs that only an apply knows. Each is the ARN that AWS would
# give the resource's name, so a policy or a target that names another environment fails.

provider "aws" {
  access_key                  = "test"
  region                      = "us-east-1"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
}

# For the std_maps alone, whose module looks the account up
mock_provider "aws" {
  alias = "mock"
}

override_resource {
  target          = module.queue["dev"].aws_sqs_queue.this_queue["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:sqs:us-east-1:123456789012:test-announcement-dev-usea1"
  }
}

override_resource {
  target          = module.dead_letter_queue["dev"].aws_sqs_queue.this_queue["announcement_dead_letter"]
  override_during = plan
  values = {
    arn = "arn:aws:sqs:us-east-1:123456789012:test-announcement-dead-letter-dev-usea1"
  }
}

override_resource {
  target          = module.topic["dev"].aws_sns_topic.this_topic["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:sns:us-east-1:123456789012:test-announcement-dev-usea1"
  }
}

override_resource {
  target          = module.key["dev"].aws_kms_key.this_key["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:kms:us-east-1:123456789012:key/dev"
  }
}

override_resource {
  target          = module.queue["prd"].aws_sqs_queue.this_queue["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:sqs:us-east-1:123456789012:test-announcement-prd-usea1"
  }
}

override_resource {
  target          = module.dead_letter_queue["prd"].aws_sqs_queue.this_queue["announcement_dead_letter"]
  override_during = plan
  values = {
    arn = "arn:aws:sqs:us-east-1:123456789012:test-announcement-dead-letter-prd-usea1"
  }
}

override_resource {
  target          = module.topic["prd"].aws_sns_topic.this_topic["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:sns:us-east-1:123456789012:test-announcement-prd-usea1"
  }
}

override_resource {
  target          = module.key["prd"].aws_kms_key.this_key["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:kms:us-east-1:123456789012:key/prd"
  }
}

override_resource {
  target          = module.queue["stg"].aws_sqs_queue.this_queue["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:sqs:us-east-1:123456789012:test-announcement-stg-usea1"
  }
}

override_resource {
  target          = module.dead_letter_queue["stg"].aws_sqs_queue.this_queue["announcement_dead_letter"]
  override_during = plan
  values = {
    arn = "arn:aws:sqs:us-east-1:123456789012:test-announcement-dead-letter-stg-usea1"
  }
}

override_resource {
  target          = module.topic["stg"].aws_sns_topic.this_topic["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:sns:us-east-1:123456789012:test-announcement-stg-usea1"
  }
}

override_resource {
  target          = module.key["stg"].aws_kms_key.this_key["announcement"]
  override_during = plan
  values = {
    arn = "arn:aws:kms:us-east-1:123456789012:key/stg"
  }
}

variables {
  ip_pool_data_map = {
    default = { name_effective = "test-default-com-usea1" }
  }
  ip_pool_key = "default"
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
      cpu = { policy_map = {}, name_effective = "unused" }
      gpu = { policy_map = {}, name_effective = "unused" }
    }
  }
  sender_address = "sender@example.com"
}

run "std_com" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "com"
    }
    workspace = "com"
  }
}

run "std_dev" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "dev"
    }
    workspace = "com"
  }
}

run "std_prd" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "prd"
    }
    workspace = "com"
  }
}

run "std_stg" {
  command = plan
  module {
    source = "../../common"
  }
  providers = {
    aws = aws.mock
  }
  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "stg"
    }
    workspace = "com"
  }
}

run "each_environment_routes_to_its_own_queue" {
  command = plan
  variables {
    std_map = run.std_com.std_map
    std_map_map = {
      dev = { std_map = run.std_dev.std_map }
      prd = { std_map = run.std_prd.std_map }
      stg = { std_map = run.std_stg.std_map }
    }
  }

  assert {
    condition     = toset(keys(output.data.env_map)) == toset(["dev", "prd", "stg"])
    error_message = "Every environment must be planned."
  }
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : v.configuration_set.configuration_set_name == "test-announcement-${env}-usea1"
    ])
    error_message = "Each environment must have its own configuration set."
  }

  # Configuration set to topic. Lists and objects are compared as JSON, since == is false for
  # equal values of different types (a tuple and a list).
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : jsonencode([
        for d in values(v.configuration_set.destination_map) : [d.sns_topic_arn, d.dimension_map, d.enabled]
      ]) == jsonencode([["arn:aws:sns:us-east-1:123456789012:test-announcement-${env}-usea1", null, true]])
    ])
    error_message = "A set's only destination must be its environment's topic."
  }
  assert {
    condition = alltrue([
      for v in values(output.data.env_map) : toset(v.configuration_set.destination_map["announcement_events"].matching_event_type_list) == toset(["BOUNCE", "COMPLAINT", "DELIVERY", "DELIVERY_DELAY", "REJECT", "RENDERING_FAILURE", "SEND"])
    ])
    error_message = "A set must publish the operational events and no open, click or subscription events."
  }

  # Topic to queue
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : jsonencode([
        for s in values(v.topic.subscription_map) : [s.endpoint, s.protocol, s.raw_message_delivery, s.dead_letter_queue_arn, keys(s.subscription_arn_map)]
        ]) == jsonencode([[
          "arn:aws:sqs:us-east-1:123456789012:test-announcement-${env}-usea1", "sqs", true,
          "arn:aws:sqs:us-east-1:123456789012:test-announcement-dead-letter-${env}-usea1", ["announcement"],
      ]])
    ])
    error_message = "A topic's one subscription must deliver raw events to its environment's queue, and what it cannot deliver to that environment's dead-letter queue."
  }
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : v.queue.redrive_policy.deadLetterTargetArn == "arn:aws:sqs:us-east-1:123456789012:test-announcement-dead-letter-${env}-usea1" && v.queue.redrive_policy.maxReceiveCount == 5
    ])
    error_message = "A message that repeatedly fails processing must go to its environment's dead-letter queue."
  }

  # Who may send
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : jsonencode([
        for s in flatten([v.topic.topic_map["announcement"].policy_doc.Statement]) : [
          s.Effect, s.Principal, contains(flatten([s.Action]), "sns:Publish"), s.Resource, s.Condition
        ]
        ]) == jsonencode([[
          "Allow", { Service = "ses.amazonaws.com" }, true, "arn:aws:sns:us-east-1:123456789012:test-announcement-${env}-usea1",
          { StringEquals = {
            "aws:SourceAccount" = "123456789012"
            "aws:SourceArn"     = "arn:aws:ses:us-east-1:123456789012:configuration-set/test-announcement-${env}-usea1"
          } }
      ]])
    ])
    error_message = "A topic must let only SES publish, for its environment's configuration set in this account."
  }
  assert {
    condition = alltrue(flatten([
      for env, v in output.data.env_map : [
        for name, policy in {
          "test-announcement-${env}-usea1"             = v.queue.iam_policy
          "test-announcement-dead-letter-${env}-usea1" = v.dead_letter_queue.iam_policy
          } : jsonencode([
            for s in policy.Statement : [s.Effect, s.Principal, s.Action, s.Resource, s.Condition]
            ]) == jsonencode([[
              "Allow", { Service = "sns.amazonaws.com" }, "sqs:SendMessage", "arn:aws:sqs:us-east-1:123456789012:${name}",
              { ArnEquals = { "aws:SourceArn" = "arn:aws:sns:us-east-1:123456789012:test-announcement-${env}-usea1" } }
        ]])
      ]
    ]))
    error_message = "A queue and its dead-letter queue must let only SNS send, for their environment's topic."
  }

  # Encryption
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : v.topic.topic_map["announcement"].kms_key == "arn:aws:kms:us-east-1:123456789012:key/${env}" && v.key.key_arn == "arn:aws:kms:us-east-1:123456789012:key/${env}"
    ])
    error_message = "A topic must use its environment's customer-managed key."
  }
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : jsonencode([
        for s in v.key.key_policy_doc.Statement : [s.Effect, s.Principal, sort(flatten([s.Action])), try(s.Condition, null)]
        ]) == jsonencode([
        ["Allow", { AWS = "arn:aws:iam::123456789012:root" }, ["kms:*"], null],
        ["Allow", { Service = "ses.amazonaws.com" }, ["kms:Decrypt", "kms:GenerateDataKey"],
          { StringEquals = { "kms:EncryptionContext:aws:sns:topicArn" = "arn:aws:sns:us-east-1:123456789012:test-announcement-${env}-usea1" } },
        ],
      ])
    ])
    error_message = "The key must admit the account and SES for its matching topic, and no other service."
  }
  assert {
    condition     = alltrue([for v in values(output.data.env_map) : v.queue.sqs_managed_sse_enabled && v.dead_letter_queue.sqs_managed_sse_enabled])
    error_message = "The queues must be encrypted at rest."
  }

  # Reading, keeping and alarms
  assert {
    condition = alltrue([
      for v in values(output.data.env_map) : v.queue.message_retention_hours == 168 && v.dead_letter_queue.message_retention_hours == 336
    ])
    error_message = "The dead-letter queue must keep messages longer than the queue."
  }
  assert {
    condition = alltrue([
      for v in values(output.data.env_map) : jsonencode([v.queue.policy_access_list, v.dead_letter_queue.policy_access_list]) == jsonencode([["pull"], []])
    ])
    error_message = "The only access policy must be the queue's read policy."
  }
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : jsonencode([
        for a in values(v.dead_letter_queue.alarm) : [
          a.alarm_action_enabled, a.metric_namespace, a.metric_name, a.metric_dimension_map,
          a.statistic_for_metric, a.statistic_comparison_operator, a.statistic_threshold_value,
        ]
        ]) == jsonencode([[
          false, "AWS/SQS", "ApproximateNumberOfMessagesVisible", { QueueName = "test-announcement-dead-letter-${env}-usea1" },
          "Maximum", "GreaterThanThreshold", 0,
      ]])
    ])
    error_message = "A message in a dead-letter queue must raise its alarm, whose own action the alert topic would refuse."
  }
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : jsonencode([v.dead_letter_alert.event_pattern_doc, v.dead_letter_alert.event_bus_name, v.dead_letter_alert.is_enabled]) == jsonencode([
        {
          detail = {
            alarmName = [one(values(v.dead_letter_queue.alarm)).name_effective]
            state     = { value = ["ALARM"] }
          }
          detail-type = ["CloudWatch Alarm State Change"]
          source      = ["aws.cloudwatch"]
        }, "default", true,
      ])
    ])
    error_message = "An enabled rule must match its dead-letter alarm's change to ALARM alone."
  }
  assert {
    condition     = length(distinct([for v in values(output.data.env_map) : one(values(v.dead_letter_queue.alarm)).name_effective])) == 3
    error_message = "Each environment's dead-letter alarm must have its own name."
  }
  assert {
    condition = alltrue([
      for env, v in output.data.env_map : v.dead_letter_alert.target_arn == "arn:aws:sns:us-east-1:123456789012:general-medium" && jsondecode(v.dead_letter_alert.input_transformer_template_string).Queue == "test-announcement-dead-letter-${env}-usea1"
    ])
    error_message = "The alert topic must get a notice that names the environment's dead-letter queue."
  }

  # Sender
  assert {
    condition     = output.data.sender.sender_address == "sender@example.com" && output.data.sender.name_simple == "sender@example.com"
    error_message = "The sender identity must be the address itself."
  }
  assert {
    condition     = output.data.sender.email_forwarding_enabled == false && output.data.sender.configuration_set_name == null
    error_message = "The sender must have forwarding disabled and no default configuration set."
  }
}

run "a_dead_letter_retention_no_longer_than_the_queues_is_refused" {
  command = plan
  variables {
    dead_letter_message_retention_hours = 168
    message_retention_hours             = 168
    std_map                             = run.std_com.std_map
    std_map_map                         = { dev = { std_map = run.std_dev.std_map } }
  }
  expect_failures = [var.dead_letter_message_retention_hours]
}
