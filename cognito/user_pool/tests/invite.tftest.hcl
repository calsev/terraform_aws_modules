# The pool-wide default invite email template must apply to pools without their own.

mock_provider "aws" {}

variables {
  cdn_global_data                      = { domain_cert_map = {} }
  dns_data                             = { domain_to_dns_zone_map = {}, domain_to_sd_zone_map = {}, region_domain_cert_map = {} }
  pool_email_from_display_name_default = "Test"
  pool_lambda_trigger_map_default      = {}
  pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } }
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
}

run "invite_email_message_template_default_applies" {
  command = plan
  variables {
    pool_invite_email_message_template_default = "Default: {username} {####}"
    pool_map = {
      inherit = {}
      own = {
        invite_email_message_template = "Own: {username} {####}"
      }
    }
  }

  assert {
    condition     = output.data["inherit"].invite_email_message_template == "Default: {username} {####}"
    error_message = "A pool without its own invite email template must use the default."
  }
  assert {
    condition     = output.data["own"].invite_email_message_template == "Own: {username} {####}"
    error_message = "A pool's own invite email template must override the default."
  }
}
