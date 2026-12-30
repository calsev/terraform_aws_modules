# The real AWS provider renders the policies and makes no call: it skips every credential,
# region and account check, and nothing is applied.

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

# As modules/app/alert_aws_account declares an account's alert topics
run "an_alert_topic_allows_cloudwatch_and_eventbridge" {
  command = plan
  variables {
    std_map          = run.std_com.std_map
    subscription_map = { "alerts@example.com" = { k_topic_list = ["general_medium"] } }
    topic_map        = { general_medium = { allow_cloudwatch = true } }
  }
  assert {
    condition     = aws_sns_topic.this_topic["general_medium"].kms_master_key_id == null
    error_message = "An event topic must stay unencrypted."
  }
  assert {
    condition = jsonencode({
      for s in flatten([jsondecode(aws_sns_topic.this_topic["general_medium"].policy).Statement]) :
      s.Sid => [s.Effect, s.Principal, sort(flatten([s.Action])), s.Condition]
      }) == jsonencode({
      CloudWatchTopicWrite = [
        "Allow", { Service = "cloudwatch.amazonaws.com" }, ["sns:Publish"],
        {
          ArnLike = {
            "aws:SourceArn" = "arn:${run.std_com.std_map.iam_partition}:cloudwatch:${run.std_com.std_map.aws_region_name}:${run.std_com.std_map.aws_account_id}:alarm:*"
          }
          StringEquals = { "aws:SourceAccount" = run.std_com.std_map.aws_account_id }
        },
      ]
      EventTopicWrite = [
        "Allow", { Service = "events.amazonaws.com" }, ["sns:Publish", "sns:TagResource", "sns:UntagResource"],
        {
          ArnLike      = { "aws:SourceArn" = "arn:aws:events:us-east-1:123456789012:rule/*" }
          StringEquals = { "aws:SourceAccount" = "123456789012" }
        },
      ]
    })
    error_message = "Only CloudWatch alarms and EventBridge rules in the topic's account and region may publish."
  }
  assert {
    condition = alltrue([
      for s in values(aws_sns_topic_subscription.this_sub) : s.protocol == "email" && s.endpoint == "alerts@example.com" && s.raw_message_delivery == false && s.redrive_policy == null
    ]) && length(aws_sns_topic_subscription.this_sub) == 1
    error_message = "An email subscription must have no dead-letter queue."
  }
  # The stack records these outputs in its config
  assert {
    condition = length(setintersection(
      concat(keys(output.data.topic_map["general_medium"]), keys(output.data.subscription_map["alerts@example.com"])),
      ["allow_cloudwatch", "dead_letter_queue_arn", "ses_configuration_set_name"],
    )) == 0
    error_message = "The outputs must not gain attributes that are unset, nor the CloudWatch switch."
  }
}

run "a_ses_topic_is_encrypted_and_redrives" {
  command = plan
  variables {
    std_map = run.std_com.std_map
    subscription_map = {
      events = {
        dead_letter_queue_arn = "arn:aws:sqs:us-east-1:123456789012:dead-letter"
        endpoint              = "arn:aws:sqs:us-east-1:123456789012:events"
        protocol              = "sqs"
        raw_message_delivery  = true
      }
    }
    topic_map = {
      events = {
        allow_events               = false
        kms_key                    = "arn:aws:kms:us-east-1:123456789012:key/events"
        ses_configuration_set_name = "announcement"
      }
    }
  }
  assert {
    condition     = aws_sns_topic.this_topic["events"].kms_master_key_id == "arn:aws:kms:us-east-1:123456789012:key/events"
    error_message = "The topic must use the given key."
  }
  assert {
    condition = jsonencode([
      for s in flatten([jsondecode(aws_sns_topic.this_topic["events"].policy).Statement]) : [s.Effect, s.Principal, s.Condition]
      ]) == jsonencode([[
        "Allow", { Service = "ses.amazonaws.com" },
        { StringEquals = {
          "aws:SourceAccount" = "123456789012"
          "aws:SourceArn"     = "arn:aws:ses:us-east-1:123456789012:configuration-set/announcement"
        } },
    ]])
    error_message = "Only SES may publish, for the named configuration set."
  }
  assert {
    condition     = aws_sns_topic_subscription.this_sub["events-events"].raw_message_delivery && jsondecode(aws_sns_topic_subscription.this_sub["events-events"].redrive_policy).deadLetterTargetArn == "arn:aws:sqs:us-east-1:123456789012:dead-letter"
    error_message = "The subscription must deliver raw messages and redrive to its dead-letter queue."
  }
}
