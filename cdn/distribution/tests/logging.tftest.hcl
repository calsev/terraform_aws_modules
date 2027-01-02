mock_provider "aws" {
  override_during = plan

  mock_resource "aws_s3_bucket" {
    defaults = { region = "us-west-2" }
  }
}

override_module {
  target = module.bucket_policy
  outputs = {
    iam_policy_doc = {}
  }
}

override_module {
  target = module.cdn_origin_bucket.module.identity_policy
  outputs = {
    data = {
      "default.example.com" = {}
      "prefix.example.com"  = {}
      "silent.example.com"  = {}
    }
  }
}

override_resource {
  target          = aws_cloudfront_distribution.this_distribution["default.example.com"]
  override_during = plan
  values = {
    arn = "arn:aws:cloudfront::123456789012:distribution/EDEFAULT"
    id  = "EDEFAULT"
  }
}

override_resource {
  target          = aws_cloudfront_distribution.this_distribution["prefix.example.com"]
  override_during = plan
  values = {
    arn = "arn:aws:cloudfront::123456789012:distribution/EPREFIX"
    id  = "EPREFIX"
  }
}

override_resource {
  target          = aws_cloudwatch_log_delivery_destination.this_log_destination["default.example.com"]
  override_during = plan
  values          = { arn = "arn:aws:logs:us-east-1:123456789012:delivery-destination:EDEFAULT" }
}

override_resource {
  target          = aws_cloudwatch_log_delivery_destination.this_log_destination["prefix.example.com"]
  override_during = plan
  values          = { arn = "arn:aws:logs:us-east-1:123456789012:delivery-destination:EPREFIX" }
}

variables {
  cdn_global_data = {
    cache_policy_map = { max_cache = { policy_id = "cache-max" } }
    domain_cert_map  = {}
    origin_request_policy_map = {
      max_cache = { policy_id = "request-max" }
    }
    web_acl_map = {
      basic_rate_limit = { waf_acl_arn = "arn:aws:wafv2:us-east-1:123456789012:global/webacl/basic/1" }
    }
  }
  dns_data = {
    domain_to_dns_zone_map = {}
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {}
  }
  domain_dns_alias_enabled_default  = false
  domain_dns_from_zone_key_default  = "example.com"
  domain_origin_dns_enabled_default = false
  name_infix_default                = false
  s3_data_map = {
    logs = { name_effective = "example-access-logs" }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-west-2"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-dev-uswe2"
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
}

run "standard_logging" {
  command = plan

  variables {
    domain_map = {
      "default.example.com" = {
        logging_bucket_key = "logs"
        origin_fqdn        = "default.example.com"
      }
      "prefix.example.com" = {
        logging_bucket_key      = "logs"
        logging_include_cookies = true
        logging_object_prefix   = "edge/requests/"
        origin_fqdn             = "prefix.example.com"
      }
      "silent.example.com" = {
        logging_include_cookies = true
        logging_object_prefix   = "unused"
        origin_fqdn             = "silent.example.com"
      }
    }
  }

  assert {
    condition     = alltrue([for distribution in aws_cloudfront_distribution.this_distribution : try(coalesce(distribution.logging_config[0].bucket), null) == null])
    error_message = "No distribution should have a legacy logging bucket."
  }

  assert {
    condition = (
      aws_cloudfront_distribution.this_distribution["prefix.example.com"].logging_config[0].include_cookies &&
      !try(aws_cloudfront_distribution.this_distribution["default.example.com"].logging_config[0].include_cookies, false) &&
      !try(aws_cloudfront_distribution.this_distribution["silent.example.com"].logging_config[0].include_cookies, false)
    )
    error_message = "Only the distribution with both cookie logging and a logging bucket should enable cookies."
  }

  assert {
    condition = (
      toset(keys(aws_cloudwatch_log_delivery_source.this_log_source)) == toset(["default.example.com", "prefix.example.com"]) &&
      toset(keys(aws_cloudwatch_log_delivery_destination.this_log_destination)) == toset(["default.example.com", "prefix.example.com"]) &&
      toset(keys(aws_cloudwatch_log_delivery.this_log_delivery)) == toset(["default.example.com", "prefix.example.com"])
    )
    error_message = "Each distribution with a logging bucket needs exactly one source, destination and delivery."
  }

  assert {
    condition = alltrue([
      for domain, source in aws_cloudwatch_log_delivery_source.this_log_source :
      source.region == "us-east-1" &&
      source.log_type == "ACCESS_LOGS" &&
      source.name == aws_cloudfront_distribution.this_distribution[domain].id &&
      source.resource_arn == aws_cloudfront_distribution.this_distribution[domain].arn &&
      aws_cloudwatch_log_delivery_destination.this_log_destination[domain].region == "us-east-1" &&
      aws_cloudwatch_log_delivery_destination.this_log_destination[domain].name == source.name &&
      aws_cloudwatch_log_delivery_destination.this_log_destination[domain].output_format == "w3c" &&
      aws_cloudwatch_log_delivery.this_log_delivery[domain].region == "us-east-1" &&
      aws_cloudwatch_log_delivery.this_log_delivery[domain].delivery_source_name == source.name &&
      aws_cloudwatch_log_delivery.this_log_delivery[domain].delivery_destination_arn == aws_cloudwatch_log_delivery_destination.this_log_destination[domain].arn
    ])
    error_message = "The distribution ID must name both ends of its W3C delivery in us-east-1."
  }

  assert {
    condition = (
      aws_cloudwatch_log_delivery_destination.this_log_destination["default.example.com"].delivery_destination_configuration[0].destination_resource_arn == "arn:aws:s3:::example-access-logs" &&
      aws_cloudwatch_log_delivery_destination.this_log_destination["prefix.example.com"].delivery_destination_configuration[0].destination_resource_arn == "arn:aws:s3:::example-access-logs/edge/requests"
    )
    error_message = "A bare bucket must use the AWS default path and a configured prefix must appear in the destination ARN."
  }

  assert {
    condition = alltrue([
      for delivery in aws_cloudwatch_log_delivery.this_log_delivery :
      delivery.field_delimiter == "\t" && join(" ", delivery.record_fields) == "date time x-edge-location sc-bytes c-ip cs-method cs(Host) cs-uri-stem sc-status cs(Referer) cs(User-Agent) cs-uri-query cs(Cookie) x-edge-result-type x-edge-request-id x-host-header cs-protocol cs-bytes time-taken x-forwarded-for ssl-protocol ssl-cipher x-edge-response-result-type cs-protocol-version fle-status fle-encrypted-fields c-port time-to-first-byte x-edge-detailed-result-type sc-content-type sc-content-len sc-range-start sc-range-end"
    ])
    error_message = "Each delivery must emit the 33 legacy fields in order with a tab delimiter."
  }
}
