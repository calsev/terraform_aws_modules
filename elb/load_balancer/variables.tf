variable "alert_level_default" {
  type    = string
  default = "general_medium"
}

variable "dns_data" {
  type = object({
    domain_to_dns_zone_map = map(object({
      dns_zone_id = string
    }))
    domain_to_sd_zone_map = map(object({
      namespace_id = string
    }))
    region_domain_cert_map = map(map(object({
      certificate_arn = string
      name_simple     = string
    })))
  })
}

variable "elb_map" {
  type = map(object({
    acm_certificate_key           = optional(string)           # Will be injected into HTTPS listener
    attached_certificate_key_list = optional(list(string), []) # Additional certificates for every HTTPS listener
    alarm_map = optional(map(object({
      alarm_action_enabled                = optional(bool)
      alarm_datapoints_to_trigger         = optional(number)
      alarm_description                   = string # Human-friendly description
      alarm_missing_data_treatment        = optional(string)
      alarm_name                          = string # Human-friendly name
      alert_level                         = optional(string)
      metric_name                         = optional(string)
      metric_namespace                    = optional(string)
      statistic_comparison_operator       = optional(string)
      statistic_evaluation_period_count   = optional(number)
      statistic_evaluation_period_seconds = optional(number)
      statistic_for_metric                = optional(string)
      statistic_threshold_percentile      = optional(number)
      statistic_threshold_value           = optional(number)
    })))
    desync_mitigation_mode                                       = optional(string)
    dns_from_zone_key                                            = optional(string)
    dns_record_client_routing_policy                             = optional(string)
    drop_invalid_header_fields                                   = optional(bool)
    enable_cross_zone_load_balancing                             = optional(bool)
    enable_deletion_protection                                   = optional(bool)
    enable_http2                                                 = optional(bool)
    enable_tls_version_and_cipher_suite_headers                  = optional(bool)
    enable_xff_client_port                                       = optional(bool)
    enable_waf_fail_open                                         = optional(bool)
    enforce_security_group_inbound_rules_on_private_link_traffic = optional(bool)
    idle_connection_timeout_seconds                              = optional(string)
    ip_address_type                                              = optional(string)
    is_internal                                                  = optional(bool)
    load_balancer_type                                           = optional(string)
    log_access_bucket                                            = optional(string)
    log_access_enabled                                           = optional(bool)
    log_connection_bucket                                        = optional(string)
    log_connection_enabled                                       = optional(bool)
    log_db_bucket                                                = optional(string)
    log_db_key                                                   = optional(string)
    routing_http_response_strict_transport_security_header_value = optional(string)
    routing_http_response_x_content_type_options_header_value    = optional(string)
    routing_http_response_x_frame_options_header_value           = optional(string)
    name_append                                                  = optional(string)
    name_include_app_fields                                      = optional(bool)
    name_infix                                                   = optional(bool)
    name_prefix                                                  = optional(string)
    name_prepend                                                 = optional(string)
    name_suffix                                                  = optional(string)
    preserve_host_header                                         = optional(bool)
    port_to_protocol_to_listener_map = optional(map(map(object({
      action_map = map(object({
        action_fixed_response_content_type = optional(string)
        action_fixed_response_message_body = optional(string)
        action_fixed_response_status_code  = optional(number)
        action_order                       = optional(number)
        action_redirect_host               = optional(string)
        action_redirect_path               = optional(string)
        action_redirect_port               = optional(number)
        action_redirect_protocol           = optional(string)
        action_redirect_query              = optional(string)
        action_redirect_status_code        = optional(string)
        action_type                        = optional(string)
      }))
      listen_ssl_policy = optional(string)
    }))))
    vpc_az_key_list             = optional(list(string))
    vpc_key                     = optional(string)
    vpc_security_group_key_list = optional(list(string))
    vpc_segment_key             = optional(string)
    waf_key                     = optional(string)
    xff_header_processing_mode  = optional(string)
  }))
}

variable "elb_alarm_map_default" {
  type = map(object({
    alarm_action_enabled                = optional(bool)
    alarm_datapoints_to_trigger         = optional(number)
    alarm_description                   = string # Human-friendly description
    alarm_missing_data_treatment        = optional(string)
    alarm_name                          = string # Human-friendly name
    alert_level                         = optional(string)
    metric_name                         = optional(string)
    metric_namespace                    = optional(string)
    statistic_comparison_operator       = optional(string)
    statistic_evaluation_period_count   = optional(number)
    statistic_evaluation_period_seconds = optional(number)
    statistic_for_metric                = optional(string)
    statistic_threshold_percentile      = optional(number)
    statistic_threshold_value           = optional(number)
  }))
  default = {
    server_5xx = {
      alarm_action_enabled                = null
      alarm_description                   = "Alarm when 5xx responses are high on %s"
      alarm_name                          = "Error Rate for %s"
      alert_level                         = null
      metric_name                         = "HTTPCode_Target_5XX_Count"
      metric_namespace                    = "AWS/ApplicationELB"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 2
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Sum"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 10
    }
    target_latency = {
      alarm_action_enabled                = null
      alarm_description                   = "Alarm when target response time is high on %s"
      alarm_name                          = "Target Latency for %s"
      alert_level                         = null
      metric_name                         = "TargetResponseTime"
      metric_namespace                    = "AWS/ApplicationELB"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 5
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Average"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 5
    }
    unhealthy_host = {
      alarm_action_enabled                = null
      alarm_description                   = "Alarm when an unhealthy host is attached to %s"
      alarm_name                          = "Unhealthy host on %s"
      alert_level                         = null
      metric_name                         = "UnHealthyHostCount"
      metric_namespace                    = "AWS/ApplicationELB"
      statistic_comparison_operator       = "GreaterThanThreshold"
      statistic_evaluation_period_count   = 2
      statistic_evaluation_period_seconds = 300
      statistic_for_metric                = "Average"
      statistic_threshold_percentile      = null
      statistic_threshold_value           = 0
    }
  }
}

variable "elb_desync_mitigation_mode_default" {
  type    = string
  default = "defensive"
  validation {
    condition     = contains(["defensive", "monitor", "strictest"], var.elb_desync_mitigation_mode_default)
    error_message = "Invalid mitigation mode"
  }
}

variable "elb_dns_record_client_routing_policy_default" {
  type        = string
  default     = "partial_availability_zone_affinity"
  description = "Ignored except for NLB"
  validation {
    condition     = contains(["any_availability_zone", "availability_zone_affinity", "partial_availability_zone_affinity"], var.elb_dns_record_client_routing_policy_default)
    error_message = "Invalid dns routing policy"
  }
}

variable "elb_dns_from_zone_key_default" {
  type    = string
  default = null
}

variable "elb_drop_invalid_header_fields_default" {
  type        = bool
  default     = true
  description = "Disabling is a medium-level security finding"
}

variable "elb_enforce_security_group_inbound_rules_on_private_link_traffic_default" {
  type        = bool
  default     = true
  description = "Ignored except for network load balancers"
}

variable "elb_enable_cross_zone_load_balancing_default" {
  type        = bool
  default     = true
  description = "value"
}

variable "elb_enable_deletion_protection_default" {
  type        = bool
  default     = true
  description = "Disabling is a medium-level security finding"
}

variable "elb_enable_http2_default" {
  type    = bool
  default = true
}

variable "elb_enable_tls_version_and_cipher_suite_headers_default" {
  type    = bool
  default = false
}

variable "elb_enable_xff_client_port_default" {
  type    = bool
  default = false
}

variable "elb_enable_waf_fail_open_default" {
  type    = bool
  default = false
}

variable "elb_idle_connection_timeout_seconds_default" {
  type    = number
  default = 60
}

variable "elb_ip_address_type_default" {
  type        = string
  default     = null
  description = "Defaults to dualstack for ALB, ipv4 for NLB. Dualstack does not support UDP listeners."
  validation {
    condition     = var.elb_ip_address_type_default == null ? true : contains(["dualstack", "dualstack-without-public-ipv4", "ipv4"], var.elb_ip_address_type_default)
    error_message = "Invalid IP address type"
  }
}

variable "elb_is_internal_default" {
  type    = bool
  default = false
}

variable "elb_load_balancer_type_default" {
  type    = string
  default = "application"
  validation {
    condition     = contains(["application", "gateway", "network"], var.elb_load_balancer_type_default)
    error_message = "Invalid load balancer type"
  }
}

variable "elb_log_access_bucket_default" {
  type    = string
  default = null
}

variable "elb_log_access_enabled_default" {
  type        = bool
  default     = null
  description = "Ignored unless a bucket is specified. Defaults to true for ALB and false for NLB. NLB requires a policy for both the bucket and the customer-managed kms key if encrypted. See https://docs.aws.amazon.com/elasticloadbalancing/latest/network/load-balancer-access-logs.html#access-logging-bucket-requirements"
}

variable "elb_log_connection_bucket_default" {
  type        = string
  default     = null
  description = "Defaults to access log bucket"
}

variable "elb_log_connection_enabled_default" {
  type        = bool
  default     = true
  description = "Ignored unless a bucket is specified"
}

variable "elb_log_db_bucket_default" {
  type        = string
  default     = null
  description = "Defaults to access log bucket"
}

variable "elb_log_db_key_default" {
  type        = string
  default     = "net_elb"
  description = "If provided an Athena DB of this name will be created. Ignored unless a bucket is specified."
}

variable "elb_preserve_host_header_default" {
  type    = bool
  default = false
}

variable "elb_type_to_port_to_protocol_to_listener_map_default" {
  type = map(map(map(object({
    action_map = map(object({
      action_fixed_response_content_type = optional(string)
      action_fixed_response_message_body = optional(string)
      action_fixed_response_status_code  = optional(number)
      action_order                       = optional(number)
      action_redirect_host               = optional(string)
      action_redirect_path               = optional(string)
      action_redirect_port               = optional(number)
      action_redirect_protocol           = optional(string)
      action_redirect_query              = optional(string)
      action_redirect_status_code        = optional(string)
      action_type                        = optional(string)
    }))
    listen_ssl_policy = optional(string)
  }))))
  default = {
    application = {
      80 = {
        HTTP = {
          action_map = {
            default_redirect = {
              action_fixed_response_content_type = null
              action_fixed_response_message_body = null
              action_fixed_response_status_code  = null
              action_order                       = 50000
              action_redirect_host               = null
              action_redirect_path               = null
              action_redirect_port               = 443
              action_redirect_protocol           = "HTTPS"
              action_redirect_query              = null
              action_redirect_status_code        = null
              action_type                        = "redirect"
            }
          }
          listen_ssl_policy = null
        }
      }
      443 = {
        HTTPS = {
          action_map = {
            default_not_found = {
              action_fixed_response_content_type = null
              action_fixed_response_message_body = "{status:\"Not Found\"}"
              action_fixed_response_status_code  = 404
              action_order                       = 50000
              action_redirect_host               = null
              action_redirect_path               = null
              action_redirect_port               = null
              action_redirect_protocol           = null
              action_redirect_query              = null
              action_redirect_status_code        = null
              action_type                        = "fixed-response"
            }
          }
          listen_ssl_policy = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"
        }
      }
      8443 = {
        HTTPS = { # This is the test port for blue-green deployments
          action_map = {
            default_not_found = {
              action_fixed_response_content_type = null
              action_fixed_response_message_body = "{status:\"Not Found\"}"
              action_fixed_response_status_code  = 404
              action_order                       = 50000
              action_redirect_host               = null
              action_redirect_path               = null
              action_redirect_port               = null
              action_redirect_protocol           = null
              action_redirect_query              = null
              action_redirect_status_code        = null
              action_type                        = "fixed-response"
            }
          }
          listen_ssl_policy = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"
        }
      }
    }
    network = {
    }
  }
  description = "These are standard listeners indexed by protocol and port. NLBs do not understand hostname or path, so typically do not have multiple listeners per port."
}

variable "elb_waf_key_default" {
  type        = string
  default     = null
  description = "Ignored for NLB. It is a medium-severity security finding for an ALB to not be associated with a WAF."
}

variable "elb_xff_header_processing_mode_default" {
  type    = string
  default = "append"
  validation {
    condition     = contains(["append", "preserve", "remove"], var.elb_xff_header_processing_mode_default)
    error_message = "Invalid XFF header processing mode"
  }
}

variable "monitor_data" {
  type = object({
    alert = object({
      topic_map = map(object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        topic_arn = string
      }))
    })
    ecs_ssm_param_map = object({
      cpu = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        name_effective = string
      })
      gpu = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
        name_effective = string
      })
    })
  })
}

variable "name_append_default" {
  type        = string
  default     = ""
  description = "Appended after key"
}

variable "name_include_app_fields_default" {
  type        = bool
  default     = false
  description = "If true, standard project context will be prefixed to the name. Ignored if not name_infix."
}

variable "name_infix_default" {
  type        = bool
  default     = true
  description = "If true, standard project prefix and resource suffix will be added to the name"
}

variable "name_prefix_default" {
  type        = string
  default     = ""
  description = "Prepended before context prefix"
}

variable "name_prepend_default" {
  type        = string
  default     = ""
  description = "Prepended before key"
}

# tflint-ignore: terraform_unused_declarations
variable "name_regex_allow_list" {
  type        = list(string)
  default     = []
  description = "By default, all punctuation is replaced by -"
}

variable "name_suffix_default" {
  type        = string
  default     = ""
  description = "Appended after context suffix"
}

variable "std_map" {
  type = object({
    access_title_map               = map(string)
    aws_account_id                 = string
    aws_region_name                = string
    config_name                    = string
    env                            = string
    iam_partition                  = string
    name_replace_regex             = string
    resource_name_prefix           = string
    resource_name_suffix           = string
    service_resource_access_action = map(map(map(list(string))))
    tags                           = map(string)
  })
}

variable "vpc_az_key_list_default" {
  type = list(string)
  default = [
    "a",
    "b",
  ]
}

variable "vpc_data_map" {
  type = map(object({
    name_simple           = string
    security_group_id_map = map(string)
    segment_map = map(object({
      route_public  = bool
      subnet_id_map = map(string)
      subnet_map = map(object({
        availability_zone_name = string
      }))
    }))
    vpc_assign_ipv6_cidr = bool
    vpc_cidr_block       = string
    vpc_id               = string
    vpc_ipv6_cidr_block  = string
  }))
}

variable "vpc_key_default" {
  type    = string
  default = null
}

variable "vpc_security_group_key_list_default" {
  type = list(string)
  default = [
    "internal_http_alt_in",
    "internal_http_in",
    "world_all_out",
    "world_http_in",
  ]
}

variable "vpc_segment_key_default" {
  type    = string
  default = "public"
}

variable "waf_data_map" {
  type = map(object({
    waf_acl_arn = string
  }))
  default     = null
  description = "Must be provided if any ELB is configured to use a WAF"
}
