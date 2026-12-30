mock_provider "aws" {
  override_during = plan
}

variables {
  dns_data = {
    domain_to_dns_zone_map = {}
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {
      us-east-1 = {
        "api.example.com" = {
          certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/api"
          name_simple     = "api.example.com"
        }
      }
    }
  }
  elb_data_map = {
    main = {
      elb_arn            = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/main/1"
      elb_dns_name       = "main.example.com"
      elb_dns_zone_id    = "Z1"
      load_balancer_type = "application"
      port_to_protocol_to_listener_map = {
        "443" = {
          HTTPS = {
            elb_listener_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:listener/app/main/1/443"
          }
        }
      }
    }
  }
  elb_target_data_map = {
    live = {
      is_nlb           = false
      target_group_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/live/1"
    }
  }
  listener_acm_certificate_key_default = "api.example.com"
  listener_dns_alias_enabled_default   = false
  listener_elb_key_default             = "main"
  listener_listen_port_default         = 443
  listener_listen_protocol_default     = "HTTPS"
  listener_map = {
    live = {
      action_map = {
        forward = { action_type = "forward" }
      }
      rule_condition_map = {
        host_match = { host_header_pattern_list = ["api.example.com", "api.example.org"] }
        path_match = { path_regex_list = ["^/(one|two/v1)/.*$"] }
      }
      rule_priority = 22000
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
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
}

run "one_rule_matches_several_hosts_and_a_path_expression" {
  command = plan

  assert {
    condition     = module.certificate.data["live"].create_cert && module.certificate.data["live"].acm_certificate_arn == var.dns_data.region_domain_cert_map[var.std_map.aws_region_name]["api.example.com"].certificate_arn
    error_message = "The rule must still attach its configured certificate."
  }
  assert {
    condition     = keys(aws_lb_listener_rule.this_rule) == ["live"] && aws_lb_listener_rule.this_rule["live"].priority == 22000
    error_message = "The target must have one rule, at its priority."
  }
  assert {
    condition     = toset(flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for h in c.host_header : h.values]])) == toset(["api.example.com", "api.example.org"])
    error_message = "The rule must match both hosts."
  }
  assert {
    condition     = flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for p in c.path_pattern : p.regex_values]]) == ["^/(one|two/v1)/.*$"]
    error_message = "The rule must match the path expression."
  }
  assert {
    condition     = alltrue(flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for p in c.path_pattern : p.values == null || try(length(p.values), 0) == 0]]))
    error_message = "A path expression must not bring plain patterns with it."
  }
  assert {
    condition     = [for t in aws_lb_listener_rule.this_rule["live"].action[0].forward[0].target_group : t.arn] == ["arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/live/1"]
    error_message = "The rule must forward to its target group."
  }
}

run "explicit_hosts_reuse_the_listener_certificate" {
  command = plan

  variables {
    listener_acm_certificate_key_default = null
    dns_data = {
      domain_to_dns_zone_map = {}
      domain_to_sd_zone_map  = {}
      region_domain_cert_map = {}
    }
  }

  assert {
    condition     = length([for cert in module.certificate.data : cert if cert.create_cert]) == 0
    error_message = "The rule must create no certificate attachments without a certificate key."
  }
  assert {
    condition     = toset(flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for h in c.host_header : h.values]])) == toset(["api.example.com", "api.example.org"])
    error_message = "The rule must keep its explicit hosts when reusing a listener certificate."
  }
}

# The certificate's host fills in for a condition that names nothing at all
run "a_path_expression_alone_matches_every_host" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          path_match = { path_regex_list = ["^/one/.*$"] }
        }
      }
    }
  }

  assert {
    condition     = length(flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : c.host_header])) == 0
    error_message = "A path expression must not add the certificate's host."
  }
}

run "plain_patterns_are_unchanged" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          host_match = {}
          path_match = { path_pattern_list = ["/one/*"] }
        }
      }
    }
  }

  assert {
    condition     = flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for h in c.host_header : h.values]]) == ["api.example.com"]
    error_message = "An empty condition must match the certificate's host."
  }
  assert {
    condition     = flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for p in c.path_pattern : p.values]]) == ["/one/*"]
    error_message = "The rule must match the plain pattern."
  }
  assert {
    condition     = alltrue(flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for p in c.path_pattern : p.regex_values == null || try(length(p.regex_values), 0) == 0]]))
    error_message = "Plain patterns must not bring an expression with them."
  }
}

run "a_query_string_condition_matches_its_key_and_value" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          host_match  = {}
          query_match = { query_string_map = { version = { key_pattern = "v", value_pattern = "1*" } } }
        }
      }
    }
  }

  assert {
    condition     = flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : [for q in c.query_string : [q.key, q.value]]]) == ["v", "1*"]
    error_message = "The rule must match the key and value patterns, not the name of the map entry."
  }
}

run "a_query_string_condition_matches_a_value_alone" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          host_match  = {}
          query_match = { query_string_map = { version = { value_pattern = "1*" } } }
        }
      }
    }
  }

  assert {
    condition     = [for q in flatten([for c in aws_lb_listener_rule.this_rule["live"].condition : c.query_string]) : q.value if q.key == null] == ["1*"]
    error_message = "The rule must match the value pattern, with no key."
  }
}

# AWS allows 5 values in a rule. Each rule here is named for the condition that holds 3 of them.
run "five_values_across_conditions_plan" {
  command = plan

  variables {
    listener_map = {
      for k, v in {
        header = { http_header_map = { X-Test = { pattern_list = ["1", "2", "3"] } } }
        host   = { host_header_pattern_list = ["1.example.com", "2.example.com", "3.example.com"] }
        method = { http_request_method_list = ["GET", "HEAD", "POST"] }
        path   = { path_pattern_list = ["/1/*", "/2/*", "/3/*"] }
        query  = { query_string_map = { for n in ["1", "2", "3"] : n => { key_pattern = "v", value_pattern = n } } }
        regex  = { path_regex_list = ["^/1/.*$", "^/2/.*$", "^/3/.*$"] }
        source = { source_ip_list = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"] }
        } : k => {
        action_map = {
          forward = { action_type = "forward", action_forward_target_group_map = { live = {} } }
        }
        rule_condition_map = {
          three = v
          two   = { http_header_map = { X-Other = { pattern_list = ["1", "2"] } } }
        }
      }
    }
  }

  assert {
    condition     = length(aws_lb_listener_rule.this_rule) == 7
    error_message = "Every rule must plan."
  }
}

run "five_source_ips_in_one_condition_plan" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          source_match = { source_ip_list = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24", "10.0.4.0/24", "10.0.5.0/24"] }
        }
      }
    }
  }

  assert {
    condition     = [for c in aws_lb_listener_rule.this_rule["live"].condition : toset(flatten([for s in c.source_ip : s.values]))] == [toset(["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24", "10.0.4.0/24", "10.0.5.0/24"])]
    error_message = "The rule must have one condition, with all five source IPs."
  }
}

run "five_paths_in_one_condition_plan" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          path_match = { path_pattern_list = ["/1/*", "/2/*", "/3/*", "/4/*", "/5/*"] }
        }
      }
    }
  }

  assert {
    condition     = [for c in aws_lb_listener_rule.this_rule["live"].condition : toset(flatten([for p in c.path_pattern : p.values]))] == [toset(["/1/*", "/2/*", "/3/*", "/4/*", "/5/*"])]
    error_message = "The rule must have one condition, with all five paths."
  }
}

# The provider plans values and conditions as sets, so AWS gets each repeat once. Each rule
# is at the limit without its repeats, and is named for what it repeats.
run "a_repeat_counts_once" {
  command = plan

  variables {
    listener_map = {
      for k, v in {
        condition = { three = { source_ip_list = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"] }, three_again = { source_ip_list = ["10.0.3.0/24", "10.0.2.0/24", "10.0.1.0/24"] } }
        header    = { three = { http_header_map = { X-Test = { pattern_list = ["1", "2", "3", "3"] } } } }
        host      = { three = { host_header_pattern_list = ["1.example.com", "2.example.com", "3.example.com", "3.example.com"] } }
        method    = { three = { http_request_method_list = ["GET", "HEAD", "POST", "POST"] } }
        path      = { three = { path_pattern_list = ["/1/*", "/2/*", "/3/*", "/3/*"] } }
        query     = { three = { query_string_map = { for k_query, v_query in { a = "1", b = "2", c = "3", d = "3" } : k_query => { key_pattern = "v", value_pattern = v_query } } } }
        regex     = { three = { path_regex_list = ["^/1/.*$", "^/2/.*$", "^/3/.*$", "^/3/.*$"] } }
        source    = { three = { source_ip_list = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24", "10.0.3.0/24"] } }
        } : k => {
        action_map = {
          forward = { action_type = "forward", action_forward_target_group_map = { live = {} } }
        }
        rule_condition_map = merge(v, {
          two = { http_header_map = { X-Other = { pattern_list = ["1", "2"] } } }
        })
      }
    }
  }

  assert {
    condition = alltrue([
      for rule in aws_lb_listener_rule.this_rule : length(rule.condition) == 2 && sum(flatten([
        for c in rule.condition : [
          length(c.query_string),
          [for b in concat(c.host_header, c.http_header, c.http_request_method, c.path_pattern, c.source_ip) : b.values == null ? 0 : length(b.values)],
          [for b in c.path_pattern : b.regex_values == null ? 0 : length(b.regex_values)],
        ]
      ])) == 5
    ])
    error_message = "Every rule must plan two conditions with five values."
  }
}

# Each rule is named for the condition that adds the sixth value to the five of the others
run "a_sixth_value_in_a_rule_is_refused" {
  command = plan

  variables {
    listener_map = {
      for k, v in {
        certificate_host = {}
        header           = { http_header_map = { X-Test = { pattern_list = ["1"] } } }
        host             = { host_header_pattern_list = ["1.example.com"] }
        method           = { http_request_method_list = ["GET"] }
        path             = { path_pattern_list = ["/1/*"] }
        query            = { query_string_map = { "1" = { key_pattern = "v", value_pattern = "1" } } }
        regex            = { path_regex_list = ["^/1/.*$"] }
        source           = { source_ip_list = ["10.0.1.0/24"] }
        } : k => {
        action_map = {
          forward = { action_type = "forward", action_forward_target_group_map = { live = {} } }
        }
        rule_condition_map = {
          one   = v
          three = { http_header_map = { X-Other = { pattern_list = ["1", "2", "3"] } } }
          two   = { http_header_map = { X-More = { pattern_list = ["1", "2"] } } }
        }
      }
    }
  }

  expect_failures = [
    aws_lb_listener_rule.this_rule["certificate_host"],
    aws_lb_listener_rule.this_rule["header"],
    aws_lb_listener_rule.this_rule["host"],
    aws_lb_listener_rule.this_rule["method"],
    aws_lb_listener_rule.this_rule["path"],
    aws_lb_listener_rule.this_rule["query"],
    aws_lb_listener_rule.this_rule["regex"],
    aws_lb_listener_rule.this_rule["source"],
  ]
}

# Paths and headers contribute four values. The host input default adds two hosts.
# With the certificate host fallback alone, the rule has five values and plans.
run "a_sixth_value_from_an_input_default_is_refused" {
  command = plan

  variables {
    listener_map = {
      live = {
        action_map = {
          forward = { action_type = "forward" }
        }
        rule_condition_map = {
          host_match   = {}
          path_match   = { host_header_pattern_list = [], path_pattern_list = ["/1/*", "/2/*"] }
          header_match = { host_header_pattern_list = [], http_header_map = { X-Test = { pattern_list = ["1", "2"] } } }
        }
      }
    }
    rule_host_header_pattern_list_default = ["1.example.com", "2.example.com"]
  }

  expect_failures = [aws_lb_listener_rule.this_rule["live"]]
}
