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

# For the std_map alone, whose module looks the account up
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

# As an account's monitoring stack declares its alert and change topics
run "every_alert_and_change_topic_lets_cloudwatch_alarms_publish" {
  command = plan
  variables {
    alert_email_address_list_default = ["alerts@example.com"]
    s3_data_map                      = { log = { name_effective = "test-log" } }
    std_map                          = run.std_com.std_map
    trail_log_bucket_key             = "log"
  }
  assert {
    condition = toset(concat(
      keys(output.data.topic_map),
      keys(output.data.metric_alert.topic.topic_map),
      )) == toset([
      "change_critical", "change_high", "change_low", "change_medium",
      "general_high", "general_low", "general_medium",
    ])
    error_message = "The module must declare the three alert and four change topics."
  }
  assert {
    condition = alltrue([
      for topic in concat(values(output.data.topic_map), values(output.data.metric_alert.topic.topic_map)) :
      anytrue([
        for s in flatten([topic.policy_doc.Statement]) :
        s.Principal == { Service = "cloudwatch.amazonaws.com" } && contains(flatten([s.Action]), "sns:Publish")
      ])
    ])
    error_message = "Every alert and change topic must let CloudWatch alarms publish."
  }
}
