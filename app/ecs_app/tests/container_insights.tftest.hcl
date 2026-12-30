mock_provider "aws" {
  override_during = plan

  mock_data "aws_ec2_instance_type" {
    defaults = {
      default_vcpus                  = 2
      supported_architectures        = ["arm64"]
      supported_root_device_types    = ["ebs"]
      supported_virtualization_types = ["hvm"]
    }
  }

  mock_data "aws_ami" {
    defaults = {
      id               = "ami-0123456789abcdef0"
      architecture     = "arm64"
      root_device_name = "/dev/xvda"
    }
  }

  mock_resource "aws_autoscaling_group" {
    defaults = { arn = "arn:aws:autoscaling:test-region-1:123456789012:autoScalingGroup:1234:autoScalingGroupName/test" }
  }
}

mock_provider "local" {
  override_during = plan
}

mock_provider "random" {
  override_during = plan
}

# Only the cluster is under test: the service and the pipeline need most of an account's data
override_module {
  target  = module.ecs_cluster.module.log_group
  outputs = { data = { api_exec = { log_group_name = "/test/api-exec" } } }
}

override_module {
  target  = module.code_build
  outputs = { data = { api = { build_map = { pipe_deploy = { name_effective = "unused" } } } } }
}

override_module {
  target  = module.code_build_role
  outputs = { data = { iam_role_arn = "unused" } }
}

override_module {
  target  = module.code_pipe
  outputs = { data = { api = {} } }
}

override_module {
  target  = module.codedeploy_app
  outputs = { data = { api = { name_effective = "unused" } } }
}

override_module {
  target  = module.codedeploy_config
  outputs = { data = { api = {} } }
}

override_module {
  target  = module.codedeploy_group
  outputs = { data = { api = { name_effective = "unused" } } }
}

override_module {
  target = module.ecs_service
  outputs = {
    data = {
      api = {
        elb_target_map = {
          api_blue  = { container_name = "unused", container_port = 80 }
          api_green = { container_name = "unused", container_port = 80 }
        }
        name_effective = "unused"
        network_mode   = "bridge"
      }
    }
  }
}

override_module {
  target = module.ecs_task
  outputs = {
    data         = { api = { task_definition_arn_latest = "unused", name_context = "api", log = { log_group_name = "unused" } } }
    registration = { api = {} }
  }
}

override_module {
  target = module.image_build
  outputs = {
    data = {
      api = {
        build_map = {}
        build_stage_list = [
          { name = "ImageBuild", action_map = { Amd = { configuration_build_project_key = "pipe_image_amd" } } },
          { name = "ImageManifest", action_map = { Deploy = { configuration_build_project_key = "pipe_image_manifest" } } },
        ]
        completion_stage_list = [{ name = "ImageComplete", action_map = { Complete = { configuration_build_project_key = "pipe_image_complete" } } }]
      }
    }
  }
}

variables {
  app_map = {
    api = {
      build_stage_list = []
      container_definition_map = {
        server = {}
      }
    }
  }
  build_image_tag_base_default                 = "stg"
  app_path_repo_root_to_spec_directory_default = "spec"
  app_path_terraform_app_to_repo_root_default  = "../../.."
  ci_cd_account_data = {
    bucket = {
      name_effective = "artifact"
      policy         = { policy_map = {} }
    }
    code_star = { connection = {} }
    log       = { log_group_name = "unused", policy_map = {} }
    policy    = { vpc_net = { iam_policy_arn = "unused" } }
    role = {
      build  = { basic = { iam_role_arn = "unused" } }
      deploy = { ecs = { iam_role_arn = "unused" } }
    }
  }
  ci_cd_build_data_map = {}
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
        for port in ["443", "8443"] : port => {
          HTTPS = {
            elb_listener_arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:listener/app/main/1/${port}"
          }
        }
      }
    }
  }
  iam_data = {
    iam_instance_profile_arn_ecs        = "arn:aws:iam::123456789012:instance-profile/test-ecs"
    iam_policy_arn_batch_submit_job     = "unused"
    iam_policy_arn_ec2_associate_eip    = "unused"
    iam_policy_arn_ec2_modify_attribute = "unused"
    iam_policy_arn_ecr_get_token        = "unused"
    iam_policy_arn_ecs_exec_ssm         = "unused"
    iam_policy_arn_ecs_start_task       = "unused"
    iam_policy_arn_ecs_task_execution   = "unused"
    iam_policy_arn_lambda_vpc           = "unused"
    iam_role_arn_backup_create          = "unused"
    iam_role_arn_batch_service          = "unused"
    iam_role_arn_batch_spot_fleet       = "unused"
    iam_role_arn_ecs_task_execution     = "unused"
    iam_role_arn_rds_monitor            = "unused"
    key_pair_map                        = {}
  }
  listener_acm_certificate_key_default = "api.example.com"
  listener_dns_alias_enabled_default   = false
  listener_elb_key_default             = "main"
  monitor_data = {
    alert = {
      topic_map = {
        general_medium = {
          policy_map = {}
          topic_arn  = "arn:aws:sns:test-region-1:123456789012:general-medium"
        }
      }
    }
    ecs_ssm_param_map = {
      cpu = { name_effective = "unused", policy_map = {} }
      gpu = { name_effective = "unused", policy_map = {} }
    }
  }
  rule_priority_default = 22000
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "prd"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "app-test-"
    resource_name_suffix           = "-stg-usea1"
    service_resource_access_action = {}
    tags                           = {}
  }
  vpc_data_map = {
    main = {
      name_simple           = "main"
      security_group_id_map = {}
      segment_map = {
        internal = {
          route_public  = false
          subnet_id_map = { a = "subnet-0123456789abcdef0", b = "subnet-1123456789abcdef0" }
          subnet_map = {
            a = { availability_zone_name = "test-region-1a" }
            b = { availability_zone_name = "test-region-1b" }
          }
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.0.0/21"
      vpc_id               = "vpc-1"
      vpc_ipv6_cidr_block  = "unused"
    }
  }
  vpc_key_default = "main"
}

run "a_production_cluster_keeps_container_insights" {
  command = plan

  assert {
    condition     = module.ecs_cluster.container_insights_setting_map["api"] == "enabled"
    error_message = "A production cluster that does not opt out must keep Container Insights."
  }
}

run "a_production_cluster_can_opt_out_of_container_insights" {
  command = plan

  variables {
    container_insights_disabled_cluster_keys = ["api"]
  }

  assert {
    condition     = module.ecs_cluster.container_insights_setting_map["api"] == "disabled"
    error_message = "The app's opt-out must reach its cluster and turn Container Insights off."
  }
}
