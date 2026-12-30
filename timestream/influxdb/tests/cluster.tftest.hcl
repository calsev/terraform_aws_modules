mock_provider "aws" {
  override_during = plan

  # The policy resource checks that its document is JSON
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }

  mock_resource "aws_iam_policy" {
    defaults = { arn = "arn:aws:iam::123456789012:policy/influx-auth-read" }
  }

  mock_resource "aws_timestreaminfluxdb_db_cluster" {
    defaults = {
      influx_auth_parameters_secret_arn = "arn:aws:secretsmanager:us-east-1:123456789012:secret:InfluxDB-auth-parameters-main-dev-usea1-AbC123"
    }
  }
}

variables {
  name_include_app_fields_default = false
  vpc_key_default                 = "main"
  vpc_data_map = {
    main = {
      name_simple           = "main"
      security_group_id_map = { internal_influx_in = "sg-influx", world_all_out = "sg-out" }
      segment_map = {
        internal = {
          route_public  = false
          subnet_id_map = { a = "subnet-a", b = "subnet-b" }
          subnet_map = {
            a = { availability_zone_name = "us-east-1a" }
            b = { availability_zone_name = "us-east-1b" }
          }
        }
      }
      vpc_assign_ipv6_cidr = false
      vpc_cidr_block       = "10.0.0.0/21"
      vpc_id               = "vpc-1"
      vpc_ipv6_cidr_block  = "unused"
    }
  }
}

# The real std_map, whose access actions the policy needs
run "std_map" {
  command = plan

  module {
    source = "../../common"
  }

  variables {
    std_var = {
      app             = "data-core"
      aws_account_id  = "123456789012"
      aws_region_name = "us-east-1"
      env             = "dev"
    }
    workspace = "dev"
  }
}

run "dev_cluster_defaults_to_enterprise_and_exports_its_token_policy" {
  command = plan

  variables {
    db_map  = { main = {} }
    std_map = run.std_map.std_map
  }

  assert {
    condition     = aws_timestreaminfluxdb_db_cluster.this["main"].db_parameter_group_identifier == "InfluxDBV3Enterprise1Node"
    error_message = "A dev cluster must default to the single-node InfluxDB 3 Enterprise parameter group."
  }

  assert {
    condition     = output.data["main"].secret_arn == "arn:aws:secretsmanager:us-east-1:123456789012:secret:InfluxDB-auth-parameters-main-dev-usea1-AbC123"
    error_message = "The output must give the cluster's auth parameters secret."
  }
  assert {
    condition     = [for k, v in output.data["main"].policy_map : k if v.iam_policy_arn != null] == ["read"]
    error_message = "The output must carry a managed read policy, and no other managed policy."
  }
  assert {
    condition     = output.data["main"].policy_map["read"].resource_map["secret"].resource_list == tolist(["arn:aws:secretsmanager:us-east-1:123456789012:secret:InfluxDB-auth-parameters-main-dev-usea1-AbC123*"])
    error_message = "The read policy must cover the cluster's own secret, named from its ARN."
  }
}

run "prd_clusters_default_to_enterprise_and_honor_an_explicit_group" {
  command = plan

  variables {
    db_map = {
      main     = {}
      override = { parameter_group_name = "InfluxDBV3Enterprise" }
    }
    std_map = merge(run.std_map.std_map, { env = "prd" })
  }

  assert {
    condition     = aws_timestreaminfluxdb_db_cluster.this["main"].db_parameter_group_identifier == "InfluxDBV3Enterprise1Node"
    error_message = "A prd cluster must default to the single-node InfluxDB 3 Enterprise parameter group."
  }
  assert {
    condition     = aws_timestreaminfluxdb_db_cluster.this["override"].db_parameter_group_identifier == "InfluxDBV3Enterprise"
    error_message = "The caller's InfluxDB parameter group must take precedence over the module default."
  }
}
