# Source IPs exempt from the rules with manual_exempt_ip_excluded. They start empty and
# people add or remove addresses by hand (infrastructure/README.md), so Terraform
# leaves their addresses alone. An IP set holds one IP version, and the public load
# balancers are dualstack, so there is one set for each.
resource "aws_wafv2_ip_set" "this_ip_set_manual_exempt" {
  for_each           = local.create_ip_set_manual_exempt_map
  addresses          = []
  description        = "IPv4 source IPs exempted by hand from the rules of ${each.value.name_effective} that allow it"
  ip_address_version = "IPV4"
  lifecycle {
    ignore_changes = [addresses]
  }
  name  = "${each.value.name_effective}-manual-exempt"
  scope = each.value.scope
  tags  = each.value.tags
}

resource "aws_wafv2_ip_set" "this_ip_set_manual_exempt_ipv6" {
  for_each           = local.create_ip_set_manual_exempt_map
  addresses          = []
  description        = "IPv6 source IPs exempted by hand from the rules of ${each.value.name_effective} that allow it"
  ip_address_version = "IPV6"
  lifecycle {
    ignore_changes = [addresses]
  }
  name  = "${each.value.name_effective}-manual-exempt-ipv6"
  scope = each.value.scope
  tags  = each.value.tags
}

resource "aws_wafv2_ip_set" "this_ip_set_rate_exclude" {
  for_each           = local.create_ip_set_rate_exclude_map
  addresses          = each.value.rate_exclude_ip_cidr_list
  description        = "Source IPs the rate rules of ${each.value.name_effective} do not count"
  ip_address_version = "IPV4"
  name               = "${each.value.name_effective}-rate-exclude"
  scope              = each.value.scope
  tags               = each.value.tags
}

resource "aws_wafv2_web_acl" "this_waf_acl" {
  for_each = local.lx_map
  association_config {
    request_body {
      dynamic "api_gateway" {
        for_each = each.value.scope == "REGIONAL" ? { this = {} } : {}
        content {
          default_size_inspection_limit = "KB_${each.value.size_inspection_limit_api_gateway_kb}"
        }
      }
      dynamic "app_runner_service" {
        for_each = each.value.scope == "REGIONAL" ? { this = {} } : {}
        content {
          default_size_inspection_limit = "KB_${each.value.size_inspection_limit_app_runner_service_kb}"
        }
      }
      dynamic "cloudfront" {
        for_each = each.value.scope == "CLOUDFRONT" ? { this = {} } : {}
        content {
          default_size_inspection_limit = "KB_${each.value.size_inspection_limit_cloudfront_distribution_kb}"
        }
      }
      dynamic "cognito_user_pool" {
        for_each = each.value.scope == "REGIONAL" ? { this = {} } : {}
        content {
          default_size_inspection_limit = "KB_${each.value.size_inspection_limit_cognito_user_pool_kb}"
        }
      }
      dynamic "verified_access_instance" {
        for_each = each.value.scope == "REGIONAL" ? { this = {} } : {}
        content {
          default_size_inspection_limit = "KB_${each.value.size_inspection_limit_verified_access_instance_kb}"
        }
      }
    }
  }
  captcha_config {
    immunity_time_property {
      immunity_time = each.value.captcha_immunity_time_seconds
    }
  }
  challenge_config {
    immunity_time_property {
      immunity_time = each.value.challenge_immunity_time_seconds
    }
  }
  dynamic "custom_response_body" {
    for_each = each.value.custom_response_map
    content {
      key          = custom_response_body.key
      content      = custom_response_body.value.content
      content_type = custom_response_body.content_type
    }
  }
  dynamic "data_protection_config" {
    for_each = length(local.data_protection_fields_map[each.key]) == 0 ? [] : [local.data_protection_fields_map[each.key]]
    content {
      dynamic "data_protection" {
        for_each = data_protection_config.value
        content {
          action = "SUBSTITUTION"
          field {
            field_keys = data_protection.value
            field_type = data_protection.key
          }
        }
      }
    }
  }
  default_action {
    dynamic "allow" {
      for_each = each.value.default_action_type == "allow" ? { this = {} } : {}
      content {
        dynamic "custom_request_handling" {
          for_each = length(each.value.default_action_header_map) == 0 ? {} : { this = {} }
          content {
            dynamic "insert_header" {
              for_each = each.value.default_action_header_map
              content {
                name  = insert_header.key
                value = insert_header.value
              }
            }
          }
        }
      }
    }
    dynamic "block" {
      for_each = each.value.default_action_type == "block" ? { this = {} } : {}
      content {
        custom_response {
          custom_response_body_key = each.value.default_action_block_custom_response_body_key
          response_code            = each.value.default_action_block_response_code
          dynamic "response_header" {
            for_each = each.value.default_action_header_map
            content {
              name  = response_header.key
              value = response_header.value
            }
          }
        }
      }
    }
  }
  lifecycle {
    precondition {
      condition     = length(distinct([for v_rule in values(each.value.rule_map) : v_rule.priority])) == length(each.value.rule_map)
      error_message = "Each rule of ${each.value.name_effective} needs its own priority."
    }
    # A rule only sees labels from rules evaluated before it, so a label match on a
    # later rule would never match
    precondition {
      condition = alltrue([
        for v_rule in values(each.value.rule_map) : v_rule.label_match_rule_key == null ? true : v_rule.priority > each.value.rule_map[v_rule.label_match_rule_key].priority && v_rule.uri_path_regex == null
      ])
      error_message = "In ${each.value.name_effective}, a rule with label_match_rule_key needs a higher priority number than the rule it names, and no uri_path_regex."
    }
    precondition {
      condition     = alltrue([for v_rule in values(each.value.rule_map) : v_rule.label_match_or_count != 1])
      error_message = "In ${each.value.name_effective}, a label match takes no or-conditions or at least two (WAF's OR takes two or more)."
    }
    # Without label_match_rule_key the rule is a plain rate rule, and these would be
    # silently left out
    precondition {
      condition = alltrue([
        for v_rule in values(each.value.rule_map) : v_rule.label_match_rule_key != null || (v_rule.label_match_or_count == 0 && !v_rule.manual_exempt_ip_excluded)
      ])
      error_message = "In ${each.value.name_effective}, label_match_* or-conditions and manual_exempt_ip_excluded need label_match_rule_key."
    }
    # A request a rule blocks, allows or challenges stops there, so only a count rule's
    # labels reach later rules
    precondition {
      condition = alltrue([
        for v_rule in values(each.value.rule_map) : v_rule.label_match_rule_key == null ? true : each.value.rule_map[v_rule.label_match_rule_key].type == "count"
      ])
      error_message = "In ${each.value.name_effective}, label_match_rule_key must name a count rule: a terminating rule's matches never reach a later rule."
    }
  }
  name = each.value.name_effective
  dynamic "rule" {
    for_each = each.value.rule_map
    content {
      action {
        dynamic "allow" {
          for_each = rule.value.type == "allow" ? { this = {} } : {}
          content {
            # AWS requires at least one header inside custom_request_handling
            dynamic "custom_request_handling" {
              for_each = length(rule.value.action_header_map) == 0 ? {} : { this = {} }
              content {
                dynamic "insert_header" {
                  for_each = rule.value.action_header_map
                  content {
                    name  = insert_header.key
                    value = insert_header.value
                  }
                }
              }
            }
          }
        }
        dynamic "block" {
          for_each = rule.value.type == "block" ? { this = {} } : {}
          content {
            custom_response {
              custom_response_body_key = rule.value.action_block_custom_response_body_key
              response_code            = rule.value.action_block_response_code
              dynamic "response_header" {
                for_each = rule.value.action_header_map
                content {
                  name  = response_header.key
                  value = response_header.value
                }
              }
            }
          }
        }
        dynamic "captcha" {
          for_each = rule.value.type == "captcha" ? { this = {} } : {}
          content {
            # AWS requires at least one header inside custom_request_handling
            dynamic "custom_request_handling" {
              for_each = length(rule.value.action_header_map) == 0 ? {} : { this = {} }
              content {
                dynamic "insert_header" {
                  for_each = rule.value.action_header_map
                  content {
                    name  = insert_header.key
                    value = insert_header.value
                  }
                }
              }
            }
          }
        }
        dynamic "challenge" {
          for_each = rule.value.type == "challenge" ? { this = {} } : {}
          content {
            # AWS requires at least one header inside custom_request_handling
            dynamic "custom_request_handling" {
              for_each = length(rule.value.action_header_map) == 0 ? {} : { this = {} }
              content {
                dynamic "insert_header" {
                  for_each = rule.value.action_header_map
                  content {
                    name  = insert_header.key
                    value = insert_header.value
                  }
                }
              }
            }
          }
        }
        dynamic "count" {
          for_each = rule.value.type == "count" ? { this = {} } : {}
          content {
            # AWS requires at least one header inside custom_request_handling
            dynamic "custom_request_handling" {
              for_each = length(rule.value.action_header_map) == 0 ? {} : { this = {} }
              content {
                dynamic "insert_header" {
                  for_each = rule.value.action_header_map
                  content {
                    name  = insert_header.key
                    value = insert_header.value
                  }
                }
              }
            }
          }
        }
      }
      captcha_config {
        immunity_time_property {
          immunity_time = rule.value.captcha_immunity_time_seconds
        }
      }
      name = rule.value.name
      # override_action # GROUP
      priority = rule.value.priority
      rule_label {
        name = rule.value.name
      }
      statement {
        # A rule with uri_path_regex matches requests by path instead of rate limiting
        # them: those whose path matches uri_path_regex and not uri_path_regex_exclude.
        dynamic "and_statement" {
          for_each = rule.value.uri_path_regex != null && rule.value.uri_path_regex_exclude != null ? { this = {} } : {}
          content {
            statement {
              regex_match_statement {
                field_to_match {
                  uri_path {}
                }
                regex_string = rule.value.uri_path_regex
                text_transformation {
                  priority = 0
                  type     = "URL_DECODE"
                }
                text_transformation {
                  priority = 1
                  type     = "LOWERCASE"
                }
              }
            }
            statement {
              not_statement {
                statement {
                  regex_match_statement {
                    field_to_match {
                      uri_path {}
                    }
                    regex_string = rule.value.uri_path_regex_exclude
                    text_transformation {
                      priority = 0
                      type     = "URL_DECODE"
                    }
                    text_transformation {
                      priority = 1
                      type     = "LOWERCASE"
                    }
                  }
                }
              }
            }
          }
        }
        # A rule with label_match_rule_key matches requests an earlier rule labeled,
        # instead of rate limiting them, narrowed by its or-conditions and, with
        # manual_exempt_ip_excluded, leaving out the manual exemption IP set.
        dynamic "and_statement" {
          for_each = rule.value.label_match_name != null && (rule.value.label_match_or_count != 0 || rule.value.manual_exempt_ip_excluded) ? { this = {} } : {}
          content {
            statement {
              label_match_statement {
                key   = rule.value.label_match_name
                scope = "LABEL"
              }
            }
            dynamic "statement" {
              for_each = rule.value.label_match_or_count != 0 ? { this = {} } : {}
              content {
                or_statement {
                  # A missing header has no size, so this matches only when it is present
                  dynamic "statement" {
                    for_each = toset(rule.value.label_match_header_present_list)
                    iterator = header
                    content {
                      size_constraint_statement {
                        comparison_operator = "GT"
                        field_to_match {
                          single_header {
                            name = lower(header.value)
                          }
                        }
                        size = 0
                        text_transformation {
                          priority = 0
                          type     = "NONE"
                        }
                      }
                    }
                  }
                  dynamic "statement" {
                    for_each = rule.value.label_match_header_prefix_map
                    iterator = header
                    content {
                      byte_match_statement {
                        field_to_match {
                          single_header {
                            name = lower(header.key)
                          }
                        }
                        positional_constraint = "STARTS_WITH"
                        search_string         = header.value
                        text_transformation {
                          priority = 0
                          type     = "NONE"
                        }
                      }
                    }
                  }
                  dynamic "statement" {
                    for_each = toset(rule.value.label_match_uri_path_prefix_list)
                    iterator = path_prefix
                    content {
                      byte_match_statement {
                        field_to_match {
                          uri_path {}
                        }
                        positional_constraint = "STARTS_WITH"
                        search_string         = lower(path_prefix.value)
                        text_transformation {
                          priority = 0
                          type     = "URL_DECODE"
                        }
                        text_transformation {
                          priority = 1
                          type     = "LOWERCASE"
                        }
                      }
                    }
                  }
                }
              }
            }
            dynamic "statement" {
              for_each = rule.value.manual_exempt_ip_excluded ? {
                ipv4 = aws_wafv2_ip_set.this_ip_set_manual_exempt[each.key].arn
                ipv6 = aws_wafv2_ip_set.this_ip_set_manual_exempt_ipv6[each.key].arn
              } : {}
              iterator = exempt
              content {
                not_statement {
                  statement {
                    ip_set_reference_statement {
                      arn = exempt.value
                    }
                  }
                }
              }
            }
          }
        }
        # byte_match_statement # STMT
        # geo_match_statement # STMT
        # ip_set_reference_statement # STMT
        dynamic "label_match_statement" {
          for_each = rule.value.label_match_name != null && rule.value.label_match_or_count == 0 && !rule.value.manual_exempt_ip_excluded ? { this = {} } : {}
          content {
            key   = rule.value.label_match_name
            scope = "LABEL"
          }
        }
        # managed_rule_group_statement # STMT
        # not_statement # STMT
        # or_statement # STMT
        dynamic "rate_based_statement" {
          for_each = rule.value.uri_path_regex == null && rule.value.label_match_name == null ? { this = {} } : {}
          content {
            aggregate_key_type = rule.value.aggregation_key_type
            # custom_key # TODO
            evaluation_window_sec = rule.value.aggregation_window_seconds
            # forwarded_ip_config # TODO
            limit = rule.value.limit
            # Narrow the rate limit to one endpoint. The path is URL-decoded and
            # lowercased first, so encoding or case variations still match.
            # rate_exclude_ip_cidr_list leaves those source IPs out of the count,
            # alone or together with the path match.
            dynamic "scope_down_statement" {
              for_each = rule.value.scope_down_uri_path_contains != null && length(each.value.rate_exclude_ip_cidr_list) == 0 ? { this = {} } : {}
              content {
                byte_match_statement {
                  field_to_match {
                    uri_path {}
                  }
                  positional_constraint = "CONTAINS"
                  search_string         = lower(rule.value.scope_down_uri_path_contains)
                  text_transformation {
                    priority = 0
                    type     = "URL_DECODE"
                  }
                  text_transformation {
                    priority = 1
                    type     = "LOWERCASE"
                  }
                }
              }
            }
            dynamic "scope_down_statement" {
              for_each = rule.value.scope_down_uri_path_contains == null && length(each.value.rate_exclude_ip_cidr_list) != 0 ? { this = {} } : {}
              content {
                not_statement {
                  statement {
                    ip_set_reference_statement {
                      arn = aws_wafv2_ip_set.this_ip_set_rate_exclude[each.key].arn
                    }
                  }
                }
              }
            }
            dynamic "scope_down_statement" {
              for_each = rule.value.scope_down_uri_path_contains != null && length(each.value.rate_exclude_ip_cidr_list) != 0 ? { this = {} } : {}
              content {
                and_statement {
                  statement {
                    byte_match_statement {
                      field_to_match {
                        uri_path {}
                      }
                      positional_constraint = "CONTAINS"
                      search_string         = lower(rule.value.scope_down_uri_path_contains)
                      text_transformation {
                        priority = 0
                        type     = "URL_DECODE"
                      }
                      text_transformation {
                        priority = 1
                        type     = "LOWERCASE"
                      }
                    }
                  }
                  statement {
                    not_statement {
                      statement {
                        ip_set_reference_statement {
                          arn = aws_wafv2_ip_set.this_ip_set_rate_exclude[each.key].arn
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
        dynamic "regex_match_statement" {
          for_each = rule.value.uri_path_regex != null && rule.value.uri_path_regex_exclude == null ? { this = {} } : {}
          content {
            field_to_match {
              uri_path {}
            }
            regex_string = rule.value.uri_path_regex
            text_transformation {
              priority = 0
              type     = "URL_DECODE"
            }
            text_transformation {
              priority = 1
              type     = "LOWERCASE"
            }
          }
        }
        # regex_pattern_set_reference_statement # STMT
        # rule_group_reference_statement # STMT
        # size_constraint_statement # STMT
        # sqli_match_statement # STMT
        # xss_match_statement # STMT
      }
      visibility_config {
        cloudwatch_metrics_enabled = rule.value.metric_enabled
        metric_name                = rule.value.metric_name
        sampled_requests_enabled   = rule.value.metric_sampled_requests_enabled
      }
    }
  }
  scope         = each.value.scope
  tags          = each.value.tags
  token_domains = each.value.token_domain_allow_list
  visibility_config {
    cloudwatch_metrics_enabled = each.value.metric_enabled
    metric_name                = each.value.name_effective
    sampled_requests_enabled   = each.value.metric_sampled_requests_enabled
  }
}

module "log" {
  source                                         = "../../waf/logging_configuration"
  firehose_data_map                              = var.firehose_data_map
  log_data_map                                   = var.log_data_map
  log_destination_log_group_key_list_default     = var.log_destination_log_group_key_list_default
  log_destination_firehose_key_list_default      = var.log_destination_firehose_key_list_default
  log_destination_s3_bucket_key_list_default     = var.log_destination_s3_bucket_key_list_default
  log_filter_map_default                         = var.log_filter_map_default
  log_filter_default_behavior_default            = var.log_filter_default_behavior_default
  log_filter_filter_map_default                  = var.log_filter_filter_map_default
  log_filter_filter_behavior_default             = var.log_filter_filter_behavior_default
  log_filter_filter_condition_map_default        = var.log_filter_filter_condition_map_default
  log_filter_filter_condition_action_default     = var.log_filter_filter_condition_action_default
  log_filter_filter_condition_label_name_default = var.log_filter_filter_condition_label_name_default
  log_filter_filter_requirement_default          = var.log_filter_filter_requirement_default
  log_map                                        = local.create_log_map
  log_redacted_field_map_default                 = var.log_redacted_field_map_default
  s3_data_map                                    = var.s3_data_map
  std_map                                        = var.std_map
}
