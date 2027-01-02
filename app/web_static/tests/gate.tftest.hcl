# A static site pipeline runs the caller's build stages, then Deploy, in every environment:
# the module adds no approval of its own, and one the caller puts last in build_stage_list
# holds Deploy. The stages are read from the output of the real pipeline module.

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
    data = { site = { build_map = { pipe_deploy = { name_effective = "deploy" } } } }
  }
}

override_module {
  target = module.pipe.module.code_pipe_role
  outputs = {
    data = { iam_role_arn = "arn:aws:iam::123456789012:role/pipe" }
  }
}

override_module {
  target = module.pipe.module.code_pipe.module.webhook_secret
  outputs = {
    data       = { site_webhook = {} }
    secret_map = { site_webhook = "unused" }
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
  ci_cd_build_data_map = {
    site = { build_map = { build = { name_effective = "build" } } }
  }
  dns_data = {
    domain_to_dns_zone_map = {}
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {}
  }
  pipe_source_code_star_connection_key_default = "github"
  pipe_source_repository_id_default            = "example/site"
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

run "a_stg_site_deploys_after_its_build" {
  command = plan

  assert {
    condition     = join(" > ", [for stage in output.data["site"].code_pipe.stage_list : stage.name]) == "Build > Deploy"
    error_message = "A stg site pipeline must add no stage before Deploy."
  }
}

run "a_prd_site_deploys_after_its_build" {
  command = plan

  variables {
    std_map = {
      access_title_map               = {}
      aws_account_id                 = "123456789012"
      aws_region_name                = "us-east-1"
      config_name                    = "test"
      env                            = "prd"
      iam_partition                  = "aws"
      name_replace_regex             = "/[^a-zA-Z0-9-]/"
      resource_name_prefix           = "app-test-"
      resource_name_suffix           = "-prd-usea1"
      service_resource_access_action = {}
      tags                           = {}
    }
  }

  assert {
    condition     = join(" > ", [for stage in output.data["site"].code_pipe.stage_list : stage.name]) == "Build > Deploy"
    error_message = "A prd site pipeline must add no stage before Deploy."
  }
}

run "a_dev_site_deploys_after_its_build" {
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
    condition     = join(" > ", [for stage in output.data["site"].code_pipe.stage_list : stage.name]) == "Build > Deploy"
    error_message = "A dev site pipeline must add no stage before Deploy."
  }
}

run "a_callers_approval_holds_the_deploy" {
  command = plan

  variables {
    site_map = {
      site = {
        build_stage_list = [
          {
            action_map = { Build = { configuration_build_project_key = "build" } }
            name       = "Build"
          },
          {
            action_map = {
              Approve = {
                category            = "Approval"
                configuration       = { CustomData = "Waits" }
                input_artifact_list = []
                owner               = "AWS"
                provider            = "Manual"
                version             = "1"
              }
            }
            name = "Gate"
          },
        ]
        origin_fqdn = "site.example.com"
      }
    }
  }

  assert {
    condition     = join(" > ", [for stage in output.data["site"].code_pipe.stage_list : stage.name]) == "Build > Gate > Deploy"
    error_message = "An approval last in build_stage_list must run just before Deploy."
  }

  assert {
    condition = (
      output.data["site"].code_pipe.stage_list[1].action_map.Approve.category == "Approval" &&
      output.data["site"].code_pipe.stage_list[1].action_map.Approve.provider == "Manual" &&
      output.data["site"].code_pipe.stage_list[1].action_map.Approve.configuration == tomap({ CustomData = "Waits" }) &&
      length(output.data["site"].code_pipe.stage_list[1].action_map.Approve.input_artifact_list) == 0
    )
    error_message = "The caller's approval must reach the pipeline unchanged, with no input artifact."
  }
}
