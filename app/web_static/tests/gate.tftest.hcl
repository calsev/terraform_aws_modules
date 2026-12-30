# A static site pipeline's Terraform gate (modules/ci_cd/apply_gate): in a stg or prd
# pipeline it sits before Deploy, which publishes the site. The pipeline's stages are
# read from the map the module hands its pipeline; every module it calls is stubbed.

mock_provider "aws" {
  override_during = plan
}

override_module {
  target = module.cdn
  outputs = {
    data = {
      site = {
        bucket  = { name_effective = "site", policy = { policy_map = { write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/write" } } } }
        cdn_arn = "arn:aws:cloudfront::123456789012:distribution/TEST"
        cdn_id  = "TEST"
      }
    }
  }
}

override_module {
  target = module.cdn_invalidate
  outputs = {
    data = { site = { policy_map = { read_write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/invalidate" } } } }
  }
}

override_module {
  target = module.code_build_role
  outputs = {
    data = { iam_role_arn = "arn:aws:iam::123456789012:role/deploy" }
  }
}

override_module {
  target = module.code_build
  outputs = {
    data = { site = { build_map = {} } }
  }
}

override_module {
  target = module.pipe
  outputs = {
    data = { site = { role = {} } }
  }
}

variables {
  cdn_global_data = {
    cache_policy_map          = {}
    domain_cert_map           = {}
    origin_request_policy_map = {}
    web_acl_map               = {}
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
  site_map = {
    site = {
      build_stage_list = [
        {
          action_map = { Build = { configuration_build_project_key = "build" } }
          name       = "Build"
        },
      ]
      origin_fqdn = "site.example.com"
    }
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "stg"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-stg-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
}

run "a_stg_site_waits_for_its_terraform_run_before_deploy" {
  command = plan

  assert {
    condition     = join(" > ", [for stage in local.create_pipe_map["site"].deploy_stage_list : stage.name]) == "Terraform > Deploy"
    error_message = "A stg site pipeline must wait for its Terraform run before Deploy."
  }
}

run "a_dev_site_does_not_wait" {
  command = plan

  variables {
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

  assert {
    condition     = join(" > ", [for stage in local.create_pipe_map["site"].deploy_stage_list : stage.name]) == "Deploy"
    error_message = "A dev site pipeline must not wait for a Terraform run."
  }
}
