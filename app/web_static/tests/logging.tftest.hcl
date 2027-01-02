# Keep the CDN module in the plan. Stub only unrelated pipeline and policy modules.
mock_provider "aws" {
  override_during = plan

  mock_resource "aws_s3_bucket" {
    defaults = { region = "us-west-2" }
  }
}

override_module {
  target  = module.cdn.module.bucket_policy
  outputs = { iam_policy_doc = {} }
}

override_module {
  target = module.cdn.module.cdn_origin_bucket.module.identity_policy
  outputs = {
    data = {
      "default.example.com" = { policy_map = { write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/write" } } }
      "prefix.example.com"  = { policy_map = { write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/write" } } }
      "silent.example.com"  = { policy_map = { write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/write" } } }
    }
  }
}

override_module {
  target = module.cdn_invalidate
  outputs = {
    data = {
      default = { policy_map = { read_write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/invalidate" } } }
      prefix  = { policy_map = { read_write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/invalidate" } } }
      silent  = { policy_map = { read_write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/invalidate" } } }
    }
  }
}

override_module {
  target  = module.code_build_role
  outputs = { data = { iam_role_arn = "arn:aws:iam::123456789012:role/deploy" } }
}

override_module {
  target = module.code_build
  outputs = {
    data = { default = { build_map = {} }, prefix = { build_map = {} }, silent = { build_map = {} } }
  }
}

override_module {
  target = module.pipe
  outputs = {
    data = { default = { role = {} }, prefix = { role = {} }, silent = { role = {} } }
  }
}

override_resource {
  target          = module.cdn.aws_cloudfront_distribution.this_distribution["default"]
  override_during = plan
  values = {
    arn = "arn:aws:cloudfront::123456789012:distribution/EDEFAULT"
    id  = "EDEFAULT"
  }
}

override_resource {
  target          = module.cdn.aws_cloudfront_distribution.this_distribution["prefix"]
  override_during = plan
  values = {
    arn = "arn:aws:cloudfront::123456789012:distribution/EPREFIX"
    id  = "EPREFIX"
  }
}

override_resource {
  target          = module.cdn.aws_cloudwatch_log_delivery_destination.this_log_destination["default"]
  override_during = plan
  values          = { arn = "arn:aws:logs:us-east-1:123456789012:delivery-destination:EDEFAULT" }
}

override_resource {
  target          = module.cdn.aws_cloudwatch_log_delivery_destination.this_log_destination["prefix"]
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
  ci_cd_account_data = {
    bucket = {
      name_effective = "artifact"
      policy         = { policy_map = {} }
    }
    code_star = {
      connection = {
        github = {
          connection_arn = "arn:aws:codestar-connections:us-east-1:123456789012:connection/test"
          policy_map     = {}
        }
      }
    }
    log    = { log_group_name = "unused", policy_map = {} }
    policy = { vpc_net = { iam_policy_arn = "unused" } }
    role = {
      build  = { basic = { iam_role_arn = "unused" } }
      deploy = { ecs = { iam_role_arn = "unused" } }
    }
  }
  ci_cd_build_data_map = {}
  dns_data = {
    domain_to_dns_zone_map = {}
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {}
  }
  domain_dns_alias_enabled_default       = false
  domain_dns_from_zone_key_default       = "example.com"
  domain_logging_include_cookies_default = true
  domain_origin_dns_enabled_default      = false
  name_infix_default                     = false
  s3_data_map = {
    logs = { name_effective = "example-access-logs" }
  }
  site_map = {
    default = {
      build_stage_list        = []
      logging_bucket_key      = "logs"
      logging_include_cookies = false
      origin_fqdn             = "default.example.com"
    }
    prefix = {
      build_stage_list      = []
      logging_bucket_key    = "logs"
      logging_object_prefix = "edge/requests"
      origin_fqdn           = "prefix.example.com"
    }
    silent = {
      build_stage_list      = []
      logging_object_prefix = "unused"
      origin_fqdn           = "silent.example.com"
    }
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
    tags                           = {}
  }
}

run "standard_logging_through_web_static" {
  command = plan

  # The CDN's resources are visible in the verbose plan, not as expressions in this test.
  assert {
    condition = (
      output.data.default.cdn.logging_bucket_name == "example-access-logs" &&
      output.data.default.cdn.logging_object_prefix == "" &&
      !output.data.default.cdn.logging_include_cookies &&
      output.data.prefix.cdn.logging_bucket_name == "example-access-logs" &&
      output.data.prefix.cdn.logging_object_prefix == "edge/requests" &&
      output.data.prefix.cdn.logging_include_cookies &&
      output.data.silent.cdn.logging_bucket_name == null
    )
    error_message = "The CDN must receive each site's effective logging bucket, prefix and cookie settings."
  }
}
