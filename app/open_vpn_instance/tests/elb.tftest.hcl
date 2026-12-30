mock_provider "aws" {
  override_during = plan

  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }

  mock_data "aws_ec2_instance_type" {
    defaults = {
      supported_architectures        = ["x86_64"]
      supported_root_device_types    = ["ebs"]
      supported_virtualization_types = ["hvm"]
    }
  }

  mock_data "aws_ami" {
    defaults = {
      id               = "ami-0123456789abcdef0"
      architecture     = "x86_64"
      root_device_name = "/dev/sda1"
    }
  }

  mock_resource "aws_lb_target_group" {
    defaults = { arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/vpn-udp/1234567890abcdef" }
  }

  mock_resource "aws_security_group" {
    defaults = { id = "sg-0123456789abcdef0" }
  }

  mock_resource "aws_eip" {
    defaults = { allocation_id = "eipalloc-0123456789abcdef0" }
  }
}

mock_provider "random" {
  override_during = plan
}

mock_provider "local" {
  override_during = plan
}

# Use the launch template and Auto Scaling modules to check the wiring. Their role and
# secrets are independent of the listener and its target.
override_module {
  target = module.instance_role["vpn"]
  outputs = {
    data = { iam_instance_profile_arn = "arn:aws:iam::123456789012:instance-profile/vpn" }
  }
}

override_module {
  target = module.instance_role["second"]
  outputs = {
    data = { iam_instance_profile_arn = "arn:aws:iam::123456789012:instance-profile/second" }
  }
}

override_module {
  target = module.license_secret
  outputs = {
    data       = { vpn = {}, second = {} }
    secret_map = { vpn = "license", second = "license" }
  }
}

override_module {
  target = module.password_secret
  outputs = {
    data       = { vpn = {}, second = {} }
    secret_map = { vpn = "{\"password\":\"password\",\"username\":\"openvpn\"}", second = "{\"password\":\"password\",\"username\":\"openvpn\"}" }
  }
}

variables {
  dns_data = {
    domain_to_dns_zone_map = {
      "example.com" = { dns_zone_id = "Z1" }
    }
    domain_to_sd_zone_map  = {}
    region_domain_cert_map = { us-east-1 = {} }
  }
  elb_data_map = {
    work_net = {
      elb_arn                          = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/net/work-net/1"
      elb_dns_name                     = "work-net.example.com"
      elb_dns_zone_id                  = "Z2"
      load_balancer_type               = "network"
      port_to_protocol_to_listener_map = {}
      vpc_security_group_id_list       = ["sg-nlb-out", "sg-nlb-vpn"]
    }
  }
  iam_data = {
    iam_instance_profile_arn_ecs        = "unused"
    iam_policy_arn_batch_submit_job     = "unused"
    iam_policy_arn_ec2_associate_eip    = "arn:aws:iam::123456789012:policy/eip"
    iam_policy_arn_ec2_modify_attribute = "arn:aws:iam::123456789012:policy/attribute"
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
  instance_backup_bucket_key_default  = "backup"
  instance_cert_contact_email_default = "certs@example.com"
  instance_dns_from_zone_key_default  = "example.com"
  instance_map = {
    vpn = {}
  }
  monitor_data = {
    alert = {
      topic_map = {
        general_medium = {
          policy_map = {}
          topic_arn  = "arn:aws:sns:us-east-1:123456789012:general-medium"
        }
      }
    }
    ecs_ssm_param_map = {
      cpu = { policy_map = {}, name_effective = "unused" }
      gpu = { policy_map = {}, name_effective = "unused" }
    }
  }
  s3_data_map = {
    backup = {
      name_effective = "backup"
      policy = {
        policy_map = {
          read_write = { iam_policy_arn = "arn:aws:iam::123456789012:policy/backup" }
        }
      }
    }
  }
  std_map = {
    access_title_map     = { read_write = "ReadWrite" }
    aws_account_id       = "123456789012"
    aws_region_name      = "us-east-1"
    config_name          = "test"
    env                  = "com"
    iam_partition        = "aws"
    name_replace_regex   = "/[^a-zA-Z0-9-]/"
    resource_name_prefix = "app-test-"
    resource_name_suffix = "-com-usea1"
    service_resource_access_action = {
      kms = {
        key  = { read_write = ["kms:Decrypt", "kms:GenerateDataKey"] }
        star = { read_write = [] }
      }
    }
    tags = {}
  }
  vpc_data_map = {
    work = {
      name_simple = "work"
      security_group_id_map = {
        internal_http_in     = "sg-internal-http"
        internal_open_vpn_in = "sg-internal-vpn"
        internal_ssh_in      = "sg-internal-ssh"
        world_all_out        = "sg-world-out"
        world_http_in        = "sg-world-http"
        world_icmp_in        = "sg-world-icmp"
        world_open_vpn_in    = "sg-world-vpn"
      }
      segment_map = {
        internal = {
          route_public  = false
          subnet_id_map = { a = "subnet-internal-a", b = "subnet-internal-b" }
          subnet_map = {
            a = { availability_zone_name = "zone-a" }
            b = { availability_zone_name = "zone-b" }
          }
        }
        public = {
          route_public  = true
          subnet_id_map = { a = "subnet-public-a", b = "subnet-public-b" }
          subnet_map = {
            a = { availability_zone_name = "zone-a" }
            b = { availability_zone_name = "zone-b" }
          }
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.72.0/21"
      vpc_id               = "vpc-work"
      vpc_ipv6_cidr_block  = null
    }
  }
  vpc_key_default = "work"
}

run "behind_the_nlb_only_the_vpn_udp_port_is_public" {
  command = plan

  variables {
    instance_elb_key_vpn_default = "work_net"
  }

  assert {
    condition     = local.lx_map["vpn"].vpc_segment_key == "internal" && length(local.create_ip_map) == 0 && length(local.create_dns_alias_map) == 0
    error_message = "Behind the NLB the server must sit in the internal segment, with no Elastic IP and no DNS record."
  }
  assert {
    condition     = keys(module.listener.data) == ["vpn_udp"]
    error_message = "The NLB must get exactly one listener for the server."
  }
  assert {
    condition = alltrue([
      for listener in local.create_elb_listener_x_map : listener.elb_key == "work_net" && listener.listen_port == 1194 && listener.listen_protocol == "UDP" && length(listener.rule_condition_map) == 0
    ])
    error_message = "The only listener must be UDP 1194 on the NLB, with no rule on any load balancer: nothing may expose 943 (web UI) or 945 (cluster API)."
  }
  assert {
    condition     = keys(local.create_elb_target_x_map) == ["vpn_udp"] && local.create_elb_target_x_map["vpn_udp"].target_port == 1194 && local.create_elb_target_x_map["vpn_udp"].target_protocol == "UDP"
    error_message = "The server must have exactly one UDP 1194 target group."
  }
  assert {
    condition = (
      module.listener.data["vpn_udp"].action_map["forward_to_service"].target_group_arn == module.target_group.data["vpn_udp"].target_group_arn &&
      toset(module.asg.data["vpn"].elb_target_group_arn_list) == toset([module.target_group.data["vpn_udp"].target_group_arn])
    )
    error_message = "The listener and the replacement's Auto Scaling group must use the same UDP target group."
  }
  assert {
    condition = alltrue([
      for sg_id in ["sg-nlb-out", "sg-nlb-vpn"] : anytrue([
        for rule in output.data["vpn"].elb_security_group.rule_map : (
          rule.type == "ingress" && rule.source_security_group_id == sg_id &&
          rule.protocol == "udp" && rule.from_port == 1194 && rule.to_port == 1194
        )
      ])
    ])
    error_message = "The server's own group must admit UDP 1194 from each of the NLB's security groups."
  }
  # The UDP target group uses a health probe on the daemon's private TCP port.
  assert {
    condition     = tostring(module.target_group.data["vpn_udp"].health_check_port) == "443" && module.target_group.data["vpn_udp"].health_check_protocol == "TCP"
    error_message = "The UDP target group must check the server's health over TCP 443."
  }
  assert {
    condition = alltrue([
      for sg_id in ["sg-nlb-out", "sg-nlb-vpn"] : anytrue([
        for rule in output.data["vpn"].elb_security_group.rule_map : (
          rule.type == "ingress" && rule.source_security_group_id == sg_id &&
          rule.protocol == "tcp" && rule.from_port == 443 && rule.to_port == 443
        )
      ])
    ])
    error_message = "The server's own group must admit the TCP 443 health check from each of the NLB's security groups."
  }
  assert {
    condition = alltrue([
      for rule in output.data["vpn"].elb_security_group.rule_map : rule.cidr_blocks == null && rule.ipv6_cidr_blocks == null && contains(["sg-nlb-out", "sg-nlb-vpn"], rule.source_security_group_id)
    ])
    error_message = "The server's own group may admit only the NLB's security groups, never a CIDR."
  }
  assert {
    condition = alltrue([
      for k_sg in local.lx_map["vpn"].vpc_security_group_key_list : !startswith(k_sg, "world_") || k_sg == "world_all_out"
    ]) && contains(module.instance_template.data["vpn"].vpc_security_group_id_list, output.data["vpn"].elb_security_group.id)
    error_message = "Behind the NLB the server must take its own group and no world ingress group."
  }
}

# The public mode without an NLB is unchanged: a public address and the public groups.
run "without_an_nlb_the_server_keeps_its_public_address" {
  command = plan

  assert {
    condition     = local.lx_map["vpn"].vpc_segment_key == "public" && keys(local.create_ip_map) == ["vpn"] && keys(local.create_dns_alias_map) == ["vpn"]
    error_message = "Without an NLB the server must sit in the public segment with an Elastic IP and its DNS record."
  }
  assert {
    condition     = length(module.listener.data) == 0 && length(local.create_elb_target_x_map) == 0 && length(local.create_elb_sg_map) == 0
    error_message = "Without an NLB the server must get no listener, target or load balancer group."
  }
  assert {
    condition     = local.lx_map["vpn"].vpc_security_group_key_list == var.vpc_security_group_key_list_public_default
    error_message = "Without an NLB the server must keep the public groups."
  }
}

# Cloud-init runs runcmd only if every item is a string. The shared template once rendered
# commands as plain YAML items, so the metadata-token commands' ": " made them mappings and
# no boot command ran (the password, the license, the source/destination check).
run "behind_the_nlb_every_boot_command_reaches_cloud_init" {
  command = plan

  variables {
    instance_elb_key_vpn_default = "work_net"
  }

  assert {
    condition = alltrue([
      for runcmd in [yamldecode(regex("(?s)#cloud-config\n(.*)\n--==MYBOUNDARY==--", module.instance_template.user_data_map["vpn"])[0]).runcmd] :
      alltrue([for cmd in runcmd : try(cmd == tostring(cmd) && length(cmd) > 0, false)])
    ])
    error_message = "Every runcmd item must be a non-empty string, or cloud-init runs none of them."
  }
  assert {
    condition = alltrue([
      for runcmd in [yamldecode(regex("(?s)#cloud-config\n(.*)\n--==MYBOUNDARY==--", module.instance_template.user_data_map["vpn"])[0]).runcmd] :
      tolist([for cmd in runcmd : cmd if try(length(cmd) > 0 && contains(compact(local.user_data_command_map["vpn"]), cmd), false)]) == compact(local.user_data_command_map["vpn"])
    ])
    error_message = "runcmd must hold every non-empty boot command of the server, with its shell text unchanged and in order."
  }
  assert {
    condition = alltrue([
      for runcmd in [yamldecode(regex("(?s)#cloud-config\\n(.*)\\n--==MYBOUNDARY==--", module.instance_template.user_data_map["vpn"])[0]).runcmd] :
      try(
        startswith(runcmd[index(runcmd, "set +x") + 1], "TOKEN=") && alltrue([
          for cmd in slice(runcmd, index(runcmd, "set +x") + 1, length(runcmd)) :
          !can(regex("^\\s*set\\s+(-[[:alpha:]]*x|-o\\s+xtrace)", cmd))
        ]),
        false
      )
    ])
    error_message = "VPN boot must turn shell tracing off before the metadata token request and keep it off while handling credentials."
  }
}

run "without_an_nlb_every_boot_command_reaches_cloud_init" {
  command = plan

  assert {
    condition = alltrue([
      for runcmd in [yamldecode(regex("(?s)#cloud-config\n(.*)\n--==MYBOUNDARY==--", module.instance_template.user_data_map["vpn"])[0]).runcmd] :
      alltrue([for cmd in runcmd : try(cmd == tostring(cmd) && length(cmd) > 0, false)])
    ])
    error_message = "Every runcmd item must be a non-empty string, or cloud-init runs none of them."
  }
  assert {
    condition = alltrue([
      for runcmd in [yamldecode(regex("(?s)#cloud-config\n(.*)\n--==MYBOUNDARY==--", module.instance_template.user_data_map["vpn"])[0]).runcmd] :
      tolist([for cmd in runcmd : cmd if try(length(cmd) > 0 && contains(compact(local.user_data_command_map["vpn"]), cmd), false)]) == compact(local.user_data_command_map["vpn"])
    ])
    error_message = "runcmd must hold every non-empty boot command of the server, with its shell text unchanged and in order."
  }
  assert {
    condition = alltrue([
      for runcmd in [yamldecode(regex("(?s)#cloud-config\\n(.*)\\n--==MYBOUNDARY==--", module.instance_template.user_data_map["vpn"])[0]).runcmd] :
      try(
        startswith(runcmd[index(runcmd, "set +x") + 1], "TOKEN=") && alltrue([
          for cmd in slice(runcmd, index(runcmd, "set +x") + 1, length(runcmd)) :
          !can(regex("^\\s*set\\s+(-[[:alpha:]]*x|-o\\s+xtrace)", cmd))
        ]),
        false
      )
    ])
    error_message = "VPN boot must turn shell tracing off before the metadata token request and keep it off while handling credentials."
  }
}

run "only_opted_in_servers_restore_and_back_up" {
  command = plan

  variables {
    instance_elb_key_vpn_default = "work_net"
    instance_map = {
      # A script at the size budget a caller's migration script is held to: 128 lines,
      # 4096 bytes.
      vpn    = { backup_migrate_script = join("", [for i in range(128) : format("%-31s\n", "#")]) }
      second = { backup_migrate_script = join("", [for i in range(128) : format("%-31s\n", "#")]) }
    }
  }

  # Supply only the ARNs normally computed on apply. The real module chooses which keys exist.
  override_resource {
    target          = module.backup_key.aws_kms_key.this_key["vpn"]
    override_during = plan
    values          = { arn = "key-vpn" }
  }

  override_resource {
    target          = module.backup_key.aws_kms_key.this_key["second"]
    override_during = plan
    values          = { arn = "key-second" }
  }

  override_resource {
    target          = module.backup_key.module.key_policy.module.this_policy.aws_iam_policy.policy["vpn_backup_key_read_write"]
    override_during = plan
    values          = { arn = "arn:aws:iam::123456789012:policy/key-vpn" }
  }

  override_resource {
    target          = module.backup_key.module.key_policy.module.this_policy.aws_iam_policy.policy["second_backup_key_read_write"]
    override_during = plan
    values          = { arn = "arn:aws:iam::123456789012:policy/key-second" }
  }

  assert {
    condition = keys(module.instance_template.data) == ["second", "vpn"] && alltrue([
      for template in module.instance_template.data : !template.monitoring_advanced_enabled
    ])
    error_message = "Every VPN launch template must use basic EC2 monitoring."
  }

  assert {
    condition = alltrue([
      for k in ["vpn", "second"] :
      local.lx_map[k].role_policy_attach_arn_map.s3_backup == var.s3_data_map["backup"].policy.policy_map["read_write"].iam_policy_arn &&
      local.lx_map[k].role_policy_attach_arn_map.kms_backup == "arn:aws:iam::123456789012:policy/key-${k}" &&
      strcontains(module.instance_template.user_data_map[k], "key_arn=key-${k}") &&
      strcontains(module.instance_template.user_data_map[k], "object=vpn/${local.lx_map[k].name_effective}/server.tar.gz")
    ]) && length(distinct([for v in local.backup_map : v.name_effective])) == 2 && toset(keys(module.backup_key.data)) == toset(["vpn", "second"])
    error_message = "The replacement needs its own stable backup prefix, key and both grants."
  }
  assert {
    condition = alltrue([
      for k in ["vpn", "second"] :
      can(regex("(?s)SetLocalPassword.*sacli start.*vpn_backup.sh boot \\|\\| exit 1.*liman Activate", module.instance_template.user_data_map[k])) &&
      length(regexall("SetLocalPassword", module.instance_template.user_data_map[k])) == 1 &&
      length([for f in yamldecode(regex("(?s)#cloud-config\n(.*)\n--==MYBOUNDARY==--", module.instance_template.user_data_map[k])[0]).write_files : f if try(f.path == "/etc/systemd/system/vpn-backup.timer" && strcontains(f.content, "OnCalendar=hourly"), false)]) == 1 &&
      strcontains(module.instance_template.user_data_map[k], "enable --now vpn-backup.timer") &&
      length(base64encode(module.instance_template.user_data_map[k])) <= 21848
    ])
    error_message = "The launch template must fit EC2 user data, set the password only before recovery, restore before license activation and install hourly backups."
  }
}

run "without_backup_only_the_bucket_grant_goes_away" {
  command = plan

  assert {
    condition     = length(module.backup_key.data) == 0 && !contains(keys(local.lx_map["vpn"].role_policy_attach_arn_map), "s3_backup") && !contains(keys(local.lx_map["vpn"].role_policy_attach_arn_map), "kms_backup") && !strcontains(module.instance_template.user_data_map["vpn"], "vpn_backup")
    error_message = "The legacy server must keep its usual boot without a backup timer, key or grants."
  }
}
