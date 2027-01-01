# Managed login is a choice. With it, every client of the pool gets a style, as its sign-in
# pages do not load without one. Without it, a pool declares nothing, whatever its tier.

mock_provider "aws" {}

variables {
  cdn_global_data = {
    domain_cert_map = {
      "auth.example.com" = {
        certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/auth"
        name_simple     = "auth.example.com"
      }
    }
  }
  dns_data = {
    domain_to_dns_zone_map = { "example.com" = { dns_zone_id = "Z1" } }
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {}
  }
  pool_dns_from_zone_key_default       = "example.com"
  pool_dns_subdomain_key_default       = "auth"
  pool_email_from_display_name_default = "Test"
  pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } }
  pool_map = {
    app = {
      client_app_map = {
        app = {}
        web = {}
      }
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
    resource_name_prefix           = "data-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
}

run "managed_login_styles_every_client" {
  command = plan
  variables {
    pool_managed_login_version_default = 2
  }

  assert {
    condition     = aws_cognito_user_pool_domain.domain["app"].managed_login_version == 2
    error_message = "The domain must use managed login."
  }
  assert {
    condition     = toset(keys(aws_cognito_managed_login_branding.client_style)) == toset(["app_app", "app_web"]) && alltrue([for v in aws_cognito_managed_login_branding.client_style : v.use_cognito_provided_values])
    error_message = "Every client must get Cognito's default style."
  }
  assert {
    condition     = toset(keys(output.data["app"].login_style_map)) == toset(["app", "web"])
    error_message = "The output must name the style of each client."
  }
}

run "a_classic_lite_pool_declares_no_style" {
  command = plan
  variables {
    pool_tier_default = "LITE"
  }

  assert {
    condition     = length(aws_cognito_managed_login_branding.client_style) == 0
    error_message = "A pool that does not choose managed login must get no style."
  }
  assert {
    condition     = output.data["app"].managed_login_version == null && aws_cognito_user_pool.this_pool["app"].user_pool_tier == "LITE"
    error_message = "A classic pool must keep its tier and declare no version."
  }
}

run "a_pool_without_a_domain_has_no_style" {
  command = plan
  variables {
    pool_dns_from_zone_key_default     = null
    pool_managed_login_version_default = 2
  }

  assert {
    condition     = length(aws_cognito_managed_login_branding.client_style) == 0
    error_message = "A pool without a domain has no sign-in pages to style."
  }
}
