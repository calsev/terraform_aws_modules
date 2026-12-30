module "name_map" {
  source                          = "../../name_map"
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_map                        = local.l0_map
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_regex_allow_list           = var.name_regex_allow_list
  name_suffix_default             = var.name_suffix_default
  std_map                         = var.std_map
}

module "vpc_map" {
  source                  = "../../vpc/id_map"
  vpc_az_key_list_default = var.vpc_az_key_list_default
  vpc_data_map            = var.vpc_data_map
  vpc_key_default         = var.vpc_key_default
  vpc_map                 = local.l0_map
}

locals {
  # The module name survives replacement of the EC2 instance and its root volume.
  backup_map = {
    for k, v in local.l1_map : k => v if v.backup_migrate_script != null
  }
  backup_file_map = {
    for k, v in local.backup_map : k => {
      "/usr/local/sbin/vpn_migrate.sh" = {
        content     = v.backup_migrate_script
        permissions = "0700"
      }
      "/usr/local/sbin/vpn_backup.sh" = {
        content     = file("${path.module}/vpn_backup.sh")
        permissions = "0700"
      }
      "/usr/local/sbin/vpn_backup.env" = {
        content     = <<-ENV
                AWS_DEFAULT_REGION=${var.std_map.aws_region_name}
                bucket=${var.s3_data_map[v.backup_bucket_key].name_effective}
                object=vpn/${v.name_effective}/server.tar.gz
                key_arn=${module.backup_key.data[k].key_arn}
        ENV
        permissions = "0600"
      }
      "/etc/systemd/system/vpn-backup.service" = {
        content     = <<-UNIT
                [Unit]
                Description=Back up OpenVPN Access Server to S3
                After=network-online.target openvpnas.service
                [Service]
                Type=oneshot
                ExecStart=/usr/local/sbin/vpn_backup.sh backup
        UNIT
        permissions = "0644"
      }
      "/etc/systemd/system/vpn-backup.timer" = {
        content     = <<-UNIT
                [Unit]
                Description=Hourly OpenVPN configuration backup
                [Timer]
                OnCalendar=hourly
                [Install]
                WantedBy=timers.target
        UNIT
        permissions = "0644"
      }
    }
  }
  create_asg_map = {
    for k, v in local.lx_map : k => merge(v, {
      launch_template_id = module.instance_template.data[k].launch_template_id
    })
  }
  create_dns_alias_map = {
    for k, v in local.lx_map : k => merge(v, {
      dns_record_list = [module.elastic_ip.data[k].eip_public_ip]
    }) if v.create_dns_alias
  }
  create_elb_sg_map = {
    for k, v in local.lx_map : k => v if v.behind_elb
  }
  create_elb_listener_1_list = flatten([
    for k, v in local.lx_map : [
      for k_list, v_list in v.elb_listener_map : merge(v, v_list, {
        k_list = k_list
      })
    ]
  ])
  create_elb_listener_x_map = {
    for v in local.create_elb_listener_1_list : v.k_list => v
  }
  create_elb_target_1_list = flatten([
    for k, v in local.lx_map : [
      for k_targ, v_targ in v.elb_target_map : merge(v, v_targ, {
        k_targ = k_targ
      })
    ]
  ])
  create_elb_target_x_map = {
    for v in local.create_elb_target_1_list : v.k_targ => v
  }
  create_ip_map = {
    for k, v in local.lx_map : k => merge(v, {
    }) if v.create_dns_alias
  }
  create_template_map = {
    for k, v in local.lx_map : k => merge(v, {
      iam_instance_profile_arn = module.instance_role[k].data.iam_instance_profile_arn
      secret_password          = jsondecode(module.password_secret.secret_map[k])["password"]
    })
  }
  l0_map = {
    for k, v in var.instance_map : k => v
  }
  l1_map = {
    for k, v in local.l0_map : k => merge(v, module.name_map.data[k], module.vpc_map.data[k], {
      backup_bucket_key  = v.backup_bucket_key == null ? var.instance_backup_bucket_key_default : v.backup_bucket_key
      cert_contact_email = v.cert_contact_email == null ? var.instance_cert_contact_email_default : v.cert_contact_email
      create_instance    = v.create_instance == null ? var.instance_create_instance_default : v.create_instance
      dns_from_zone_key  = v.dns_from_zone_key == null ? var.instance_dns_from_zone_key_default : v.dns_from_zone_key
      elb_key_vpn        = v.elb_key_vpn == null ? var.instance_elb_key_vpn_default : v.elb_key_vpn
    })
  }
  l2_map = {
    for k, v in local.l0_map : k => {
      auto_scaling_num_instances_min = local.l1_map[k].create_instance ? 1 : 0
      behind_elb                     = local.l1_map[k].elb_key_vpn != null
      dns_from_fqdn                  = v.dns_from_fqdn == null ? "vpn.${local.l1_map[k].dns_from_zone_key}" : v.dns_from_fqdn
      role_policy_attach_arn_map = merge({
        attribute_modify = var.iam_data.iam_policy_arn_ec2_modify_attribute
        eip_associate    = var.iam_data.iam_policy_arn_ec2_associate_eip
        }, v.backup_migrate_script == null ? {} : {
        s3_backup  = var.s3_data_map[local.l1_map[k].backup_bucket_key].policy.policy_map["read_write"].iam_policy_arn
        kms_backup = module.backup_key.data[k].policy_map["read_write"].iam_policy_arn
      })
    }
  }
  l3_map = {
    for k, v in local.l0_map : k => {
      create_dns_alias = local.l1_map[k].create_instance && local.l1_map[k].dns_from_zone_key != null && !local.l2_map[k].behind_elb
      # Behind the network load balancer, only the VPN daemon's UDP port is public. Its
      # health check uses the daemon's TCP port, which stays private. The web UI (943) and
      # cluster API (945) get no listener: they are reached over the VPN or from the VPC.
      elb_listener_map = local.l2_map[k].behind_elb ? {
        "${k}_udp" = {
          acm_certificate_key = null
          elb_key             = local.l1_map[k].elb_key_vpn
          listen_port         = 1194
          listen_protocol     = "UDP"
          rule_condition_map  = {}
          rule_priority       = null
        }
      } : {}
      elb_security_group_key = local.l2_map[k].behind_elb ? "${k}_elb_in" : null
      elb_target_map = local.l2_map[k].behind_elb ? {
        "${k}_udp" = {
          health_check_port     = 443 # Health check is mandatory but does not support UDP
          health_check_protocol = null
          target_port           = 1194
          target_protocol       = "UDP"
        }
      } : {}
      vpc_segment_key = v.vpc_segment_key == null ? var.vpc_segment_key_default == null ? local.l2_map[k].behind_elb ? "internal" : "public" : var.vpc_segment_key_default : v.vpc_segment_key
    }
  }
  l4_map = {
    for k, v in local.l0_map : k => {
      elb_target_group_key_list = keys(local.l3_map[k].elb_target_map)
      # Behind the load balancer the instance also gets its own group, which admits the
      # daemon's traffic only from the load balancer's security groups (see elb_sg).
      vpc_security_group_key_list = local.l2_map[k].behind_elb ? concat(
        v.vpc_security_group_key_list == null ? var.vpc_security_group_key_list_elb_default : v.vpc_security_group_key_list,
        [local.l3_map[k].elb_security_group_key],
      ) : v.vpc_security_group_key_list == null ? var.vpc_security_group_key_list_public_default : v.vpc_security_group_key_list
    }
  }
  lx_map = {
    for k, v in local.l0_map : k => merge(local.l1_map[k], local.l2_map[k], local.l3_map[k], local.l4_map[k])
  }
  # The server's boot commands, which the shared template renders into cloud-init's runcmd
  user_data_command_map = {
    for k, v in local.create_template_map : k => [
      "set +x", # Keep the metadata token and VPN credentials out of the boot trace.
      "TOKEN=$(curl -X PUT 'http://169.254.169.254/latest/api/token' -H 'X-aws-ec2-metadata-token-ttl-seconds: 21600')",
      "EC2_INSTANCE_ID=$(curl -H \"X-aws-ec2-metadata-token: $TOKEN\" -s http://169.254.169.254/latest/meta-data/instance-id)",
      v.create_dns_alias ? "aws ec2 associate-address --allow-reassociation --instance-id $EC2_INSTANCE_ID --allocation-id ${module.elastic_ip.data[k].eip_allocation_id}" : "",
      "aws ec2 modify-instance-attribute --region ${var.std_map.aws_region_name} --no-source-dest-check --instance-id $EC2_INSTANCE_ID",
      "hostnamectl set-hostname '${v.dns_from_fqdn}'",
      v.create_dns_alias ? "snap install --classic certbot" : "",
      v.create_dns_alias ? "ln -s /snap/bin/certbot /usr/bin/certbot" : "",
      v.create_dns_alias ? "certbot certonly --standalone -n --preferred-challenges http --agree-tos -m ${v.cert_contact_email} -d ${v.dns_from_fqdn}" : "",
      v.create_dns_alias ? "sacli --key 'cs.priv_key' --value_file '/etc/letsencrypt/live/${v.dns_from_fqdn}/privkey.pem' ConfigPut" : "",
      v.create_dns_alias ? "sacli --key 'cs.cert' --value_file '/etc/letsencrypt/live/${v.dns_from_fqdn}/fullchain.pem' ConfigPut" : "",
      "cd /usr/local/openvpn_as/scripts",
      "sacli --user openvpn --new_pass='${v.secret_password}' SetLocalPassword",
      "sacli start",
      # Restore userprop.db last so the saved admin password wins over the initial one.
      v.backup_migrate_script != null ? "/usr/local/sbin/vpn_backup.sh boot || exit 1" : "",
      "./liman Activate '${module.license_secret.secret_map[k]}'",
    ]
  }
  # The VPC data the instance template resolves its group keys from: the given VPCs, plus
  # each behind-ELB instance's own group in its VPC.
  vpc_data_map_instance = {
    for k_vpc, v_vpc in var.vpc_data_map : k_vpc => merge(v_vpc, {
      security_group_id_map = merge(v_vpc.security_group_id_map, merge([
        for k, v in local.create_elb_sg_map : module.elb_sg[k].data[k_vpc].security_group_id_map if v.vpc_key == k_vpc
      ]...))
    })
  }
  output_data = {
    for k, v in local.lx_map : k => merge(
      {
        for k_attr, v_attr in v : k_attr => v_attr if k_attr != "backup_migrate_script"
      },
      {
        auto_scaling_group = module.asg.data[k]
        elastic_ip         = v.create_dns_alias ? module.elastic_ip.data[k] : null
        elb_security_group = v.behind_elb ? module.elb_sg[k].data[v.vpc_key].security_group_map[v.elb_security_group_key] : null
        elb_listener = {
          for k_list, _ in v.elb_listener_map : k_list => module.listener.data[k_list]
        }
        elb_target = {
          for k_targ, _ in v.elb_target_map : k_targ => module.target_group.data[k_targ]
        }
        dns_alias         = v.create_dns_alias ? module.dns_alias.data[k] : null
        instance_template = module.instance_template.data[k]
        license_secret    = module.license_secret.data[k]
        password_secret   = module.password_secret.data[k]
        role              = module.instance_role[k].data
      }
    )
  }
}
