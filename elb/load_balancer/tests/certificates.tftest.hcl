mock_provider "aws" {
  override_during = plan
}

override_resource {
  target          = module.elb_listener.aws_lb_listener.this_listener["main_443_HTTPS"]
  override_during = plan
  values          = { arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:listener/app/main/1/443" }
}

override_resource {
  target          = module.elb_listener.aws_lb_listener.this_listener["main_8443_HTTPS"]
  override_during = plan
  values          = { arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:listener/app/main/1/8443" }
}

variables {
  dns_data = {
    domain_to_dns_zone_map = { "example.com" = { dns_zone_id = "Z1" } }
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = {
      us-east-1 = {
        for name in ["default", "api", "chat"] : name => {
          certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/${name}"
          name_simple     = "${name}.example.com"
        }
      }
    }
  }
  elb_dns_from_zone_key_default = "example.com"
  elb_alarm_map_default         = {}
  elb_log_db_key_default        = null
  elb_map = {
    main = {
      acm_certificate_key           = "default"
      attached_certificate_key_list = ["api", "chat"]
    }
    other = {
      acm_certificate_key = "default"
    }
  }
  monitor_data = {
    alert = { topic_map = {} }
    ecs_ssm_param_map = {
      cpu = { policy_map = {}, name_effective = "cpu" }
      gpu = { policy_map = {}, name_effective = "gpu" }
    }
  }
  vpc_data_map = {
    main = {
      name_simple           = "main"
      security_group_id_map = {}
      segment_map = {
        public = {
          route_public  = true
          subnet_id_map = { a = "subnet-12345678", b = "subnet-87654321" }
          subnet_map    = {}
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.0.0/16"
      vpc_id               = "vpc-12345678"
      vpc_ipv6_cidr_block  = null
    }
  }
  vpc_key_default = "main"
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

run "additional_certificates_on_both_https_listeners" {
  command = plan

  assert {
    condition = length(aws_lb_listener_certificate.this_cert) == 4 && alltrue(flatten([
      for port in [443, 8443] : [
        for key in ["api", "chat"] :
        aws_lb_listener_certificate.this_cert["main_${port}_HTTPS/${key}"].listener_arn == output.data.main.port_to_protocol_to_listener_map[port].HTTPS.elb_listener_arn &&
        aws_lb_listener_certificate.this_cert["main_${port}_HTTPS/${key}"].certificate_arn == var.dns_data.region_domain_cert_map["us-east-1"][key].certificate_arn
      ]
    ]))
    error_message = "Each HTTPS listener must carry both additional certificates, and only those two."
  }

  assert {
    condition     = output.data.main.attached_certificate_key_list == tolist(["api", "chat"]) && length(output.data.other.attached_certificate_key_list) == 0
    error_message = "The output must list the additional certificates for each load balancer separately."
  }
}
