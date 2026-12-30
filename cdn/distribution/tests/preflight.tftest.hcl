# CORS preflight per domain (response_cors_preflight_enabled): the origin request policy of
# the distribution and the CORS rule of the origin bucket.
#
# The bucket's rule is read from the bucket module's output, as a test cannot read the
# resources of a child module: that module creates the rule exactly where its cors_enabled
# is true.

mock_provider "aws" {}

# These policies need the full access map of std_map; the CORS settings do not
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
      "files.example.com" = {}
      "site.example.com"  = {}
    }
  }
}

variables {
  cdn_global_data = {
    cache_policy_map = {
      max_cache = { policy_id = "cache-max" }
    }
    domain_cert_map = {
      "files.example.com" = { certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/files" }
      "other.example.com" = { certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/other" }
      "site.example.com"  = { certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/site" }
    }
    origin_request_policy_map = {
      custom    = { policy_id = "request-custom" }
      max_cache = { policy_id = "request-max" }
    }
    web_acl_map = {
      basic_rate_limit = { waf_acl_arn = "arn:aws:wafv2:us-east-1:123456789012:global/webacl/basic/1" }
    }
  }
  dns_data = {
    domain_to_dns_zone_map = {
      "example.com" = { dns_zone_id = "Z123" }
    }
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {}
  }
  domain_dns_from_zone_key_default = "example.com"
  name_infix_default               = false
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
    tags                           = { Owner = "test" }
  }
}

# Leaves out both the domains' setting and the module's default for it, as the stacks with
# signed file domains do
run "preflight_is_off_by_default" {
  command = plan
  variables {
    domain_map = {
      "files.example.com" = {
        origin_dns_enabled        = false
        origin_fqdn               = "files.example.com"
        origin_request_policy_key = "custom"
      }
      "site.example.com" = {
        origin_fqdn = "site.example.com"
      }
    }
  }

  assert {
    condition     = aws_cloudfront_distribution.this_distribution["files.example.com"].default_cache_behavior[0].origin_request_policy_id == "request-custom"
    error_message = "Without preflight, a distribution must use the policy of its origin_request_policy_key."
  }
  assert {
    condition     = aws_cloudfront_distribution.this_distribution["site.example.com"].default_cache_behavior[0].origin_request_policy_id == "request-max"
    error_message = "Without preflight, a distribution without a key must use the policy of the default key."
  }
  assert {
    condition     = output.data["files.example.com"].bucket.cors_enabled == false
    error_message = "Without preflight, a bucket without a website must get no CORS rule."
  }
  assert {
    condition     = output.data["site.example.com"].bucket.cors_enabled == true
    error_message = "Without preflight, a website bucket must keep its CORS rule: pass null to the bucket module, not false."
  }
}

run "preflight_on_one_domain" {
  command = plan
  variables {
    domain_map = {
      "files.example.com" = {
        origin_dns_enabled                = false
        origin_fqdn                       = "files.example.com"
        origin_request_policy_key         = "custom"
        response_cors_allowed_origin_list = ["*"]
        response_cors_preflight_enabled   = true
      }
      "site.example.com" = {
        origin_fqdn                     = "site.example.com"
        origin_request_policy_key       = "custom"
        response_cors_preflight_enabled = false
      }
    }
  }

  assert {
    condition     = aws_cloudfront_distribution.this_distribution["files.example.com"].default_cache_behavior[0].origin_request_policy_id == "88a5eaf4-2fd4-4709-b370-b4c650ea3fcf"
    error_message = "With preflight, the distribution must use the AWS-managed policy Managed-CORS-S3Origin."
  }
  assert {
    condition     = output.data["files.example.com"].bucket.cors_enabled == true
    error_message = "With preflight, the bucket must get a CORS rule."
  }
  assert {
    condition     = output.data["files.example.com"].bucket.cors_allowed_origins == tolist(["*"])
    error_message = "The bucket's CORS rule must allow the domain's own allowed origins."
  }
  assert {
    condition     = aws_cloudfront_distribution.this_distribution["site.example.com"].default_cache_behavior[0].origin_request_policy_id == "request-custom"
    error_message = "A domain with preflight off must keep its configured policy beside one with it on."
  }
  assert {
    condition     = output.data["site.example.com"].bucket.cors_enabled == true && !contains(output.data["site.example.com"].bucket.cors_allowed_origins, "*")
    error_message = "A website bucket with preflight off must keep its own CORS rule beside a domain with it on."
  }
}

run "domains_sharing_a_bucket_must_agree" {
  command = plan
  variables {
    domain_map = {
      "files.example.com" = {
        origin_dns_enabled                = false
        origin_fqdn                       = "files.example.com"
        response_cors_allowed_origin_list = ["*"]
        response_cors_preflight_enabled   = true
      }
      "other.example.com" = {
        origin_dns_enabled                = false
        origin_fqdn                       = "files.example.com"
        response_cors_allowed_origin_list = ["*"]
      }
    }
  }
  expect_failures = [aws_cloudfront_distribution.this_distribution]
}
