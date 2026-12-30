mock_provider "aws" {}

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
    tags                           = { Owner = "test" }
  }
  waf_map = {
    query_only = {
      redacted_query_argument_list = ["code", "state"]
    }
    header_only = {
      redacted_header_list = ["authorization", "x-patient-uuid"]
    }
    combined = {
      redacted_header_list         = ["authorization", "x-patient-uuid"]
      redacted_query_argument_list = ["code", "state"]
    }
    unprotected = {}
  }
}

run "substitute_only_the_configured_fields" {
  command = plan

  assert {
    condition = alltrue([
      for acl_key, expected_fields in {
        query_only  = { SINGLE_QUERY_ARGUMENT = ["code", "state"] }
        header_only = { SINGLE_HEADER = ["authorization", "x-patient-uuid"] }
        combined = {
          SINGLE_HEADER         = ["authorization", "x-patient-uuid"]
          SINGLE_QUERY_ARGUMENT = ["code", "state"]
        }
        } : length(aws_wafv2_web_acl.this_waf_acl[acl_key].data_protection_config) == 1 && alltrue([
          for config in aws_wafv2_web_acl.this_waf_acl[acl_key].data_protection_config :
          alltrue([for protection in config.data_protection : protection.action == "SUBSTITUTION"])
          && tomap({
            for protection in config.data_protection :
            protection.field[0].field_type => toset(protection.field[0].field_keys)
          }) == tomap({ for field_type, field_keys in expected_fields : field_type => toset(field_keys) })
      ])
    ])
    error_message = "Each configured ACL must substitute exactly its selected fields in one data protection configuration."
  }

  assert {
    condition     = length(aws_wafv2_web_acl.this_waf_acl["unprotected"].data_protection_config) == 0
    error_message = "An ACL without protected fields must omit data protection."
  }
}
