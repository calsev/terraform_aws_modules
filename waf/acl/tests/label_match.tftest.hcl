# Label-match rules: a count rule labels the requests over its limit, and later rules
# match that label instead of rate limiting, narrowed by or-conditions and leaving out
# the manual exemption IP sets. A broken label rule fails open (nothing is blocked), so
# these check the planned statements, not only that the module plans.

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
    test = {
      rule_map = {
        ip = {
          type = "count"
        }
        ip_app = {
          label_match_header_present_list  = ["Authorization"]
          label_match_header_prefix_map    = { "user-agent" = "Example/" }
          label_match_rule_key             = "ip"
          label_match_uri_path_prefix_list = ["/v1/auth/"]
          manual_exempt_ip_excluded        = true
          priority                         = 5
          type                             = "count"
        }
        ip_block = {
          label_match_rule_key      = "ip"
          manual_exempt_ip_excluded = true
          priority                  = 6
          type                      = "block"
        }
      }
    }
  }
}

run "label_rules_match_the_count_rules_label" {
  command = plan

  assert {
    condition     = aws_wafv2_ip_set.this_ip_set_manual_exempt["test"].ip_address_version == "IPV4" && aws_wafv2_ip_set.this_ip_set_manual_exempt_ipv6["test"].ip_address_version == "IPV6"
    error_message = "Rules with manual_exempt_ip_excluded need an IPv4 and an IPv6 exemption set (the load balancers are dualstack)."
  }

  assert {
    condition = length([
      for r in aws_wafv2_web_acl.this_waf_acl["test"].rule : r
      if r.name == "test-ip" && length(r.action[0].count) == 1 && length(r.statement[0].rate_based_statement) == 1 && contains([for l in r.rule_label : l.name], "test-ip")
    ]) == 1
    error_message = "The ip rule must rate limit, count and label its matches, not block them."
  }

  assert {
    condition = length([
      for r in aws_wafv2_web_acl.this_waf_acl["test"].rule : r
      if r.name == "test-ip-block"
      && length(r.action[0].block) == 1
      && length(r.statement[0].rate_based_statement) == 0
      && length(r.statement[0].and_statement[0].statement) == 3
      && r.statement[0].and_statement[0].statement[0].label_match_statement[0].key == "test-ip"
      && length([for s in r.statement[0].and_statement[0].statement : s if length(s.not_statement) == 1]) == 2
    ]) == 1
    error_message = "ip_block must block what ip labeled, except both manual exemption sets, without its own rate limit."
  }

  assert {
    condition = length([
      for r in aws_wafv2_web_acl.this_waf_acl["test"].rule : r
      if r.name == "test-ip-app"
      && length(r.action[0].count) == 1
      && length(r.statement[0].and_statement[0].statement) == 4
      && r.statement[0].and_statement[0].statement[0].label_match_statement[0].key == "test-ip"
      && length(r.statement[0].and_statement[0].statement[1].or_statement[0].statement) == 3
    ]) == 1
    error_message = "ip_app must count what ip labeled that meets one of its three or-conditions, except both manual exemption sets."
  }
}

run "a_label_match_on_a_terminating_rule_is_refused" {
  command = plan

  variables {
    waf_map = {
      test = {
        rule_map = {
          ip = {
            type = "block"
          }
          ip_block = {
            label_match_rule_key = "ip"
            priority             = 6
            type                 = "block"
          }
        }
      }
    }
  }

  expect_failures = [aws_wafv2_web_acl.this_waf_acl]
}

run "an_exemption_without_a_label_match_is_refused" {
  command = plan

  variables {
    waf_map = {
      test = {
        rule_map = {
          ip = {
            manual_exempt_ip_excluded = true
          }
        }
      }
    }
  }

  expect_failures = [aws_wafv2_web_acl.this_waf_acl]
}

run "a_label_match_before_its_rule_is_refused" {
  command = plan

  variables {
    waf_map = {
      test = {
        rule_map = {
          ip = {
            priority = 6
            type     = "count"
          }
          ip_block = {
            label_match_rule_key = "ip"
            priority             = 1
            type                 = "block"
          }
        }
      }
    }
  }

  expect_failures = [aws_wafv2_web_acl.this_waf_acl]
}
