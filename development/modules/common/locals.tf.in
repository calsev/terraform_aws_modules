locals {
  access_title_map = {
    public_read       = "PublicRead"
    public_read_write = "PublicReadWrite"
    public_write      = "PublicWrite"
    pull              = "Pull"
    push              = "Push"
    read              = "Read"
    read_write        = "ReadWrite"
    write             = "Write"
  }
  aws_region_abbreviation = local.aws_region_to_abbrev[var.std_var.aws_region_name]
  aws_region_to_abbrev = {
    us-east-1      = "usea1"
    us-east-2      = "usea2"
    us-west-1      = "uswe1"
    us-west-2      = "uswe2"
    us-gov-west-1  = "ugwe2"
    ca-central-1   = "cace1"
    eu-west-1      = "euwe1"
    eu-west-2      = "euwe2"
    eu-central-1   = "euce1"
    eu-south-1     = "euso1"
    ap-southeast-1 = "apse1"
    ap-southeast-2 = "apse2"
    ap-south-1     = "apso1"
    ap-northeast-1 = "apne1"
    ap-northeast-2 = "apne2"
    sa-east-1      = "saea1"
    cn-north-1     = "cnno1"
  }
  collaborator_map = {
    for k_acct, v_acct in local.collaborator_raw_map : k_acct => {
      aws_account_id = v_acct.aws_account_id
      root_user      = "arn:${local.iam_partition}:iam::${v_acct.aws_account_id}:root"
      user_list      = v_acct.user_list
      user_arn_list  = [for user in v_acct.user_list : "arn:${local.iam_partition}:iam::${v_acct.aws_account_id}:user/${user}"]
    }
  }
  config_name          = replace("config_${var.std_var.app}_${var.std_var.env}_${local.aws_region_abbreviation}", "-", "_")
  config_name_suffix   = "_${local.config_name}"
  iam_partition        = var.std_var.iam_partition == null ? "aws" : var.std_var.iam_partition
  name_context         = replace("${local.resource_name_prefix}${local.resource_name_suffix}", "--", "-")
  name_replace_regex   = "/[_./$]/"
  resource_name_prefix = replace("${var.std_var.app}-", local.name_replace_regex, "-")
  resource_name_suffix = replace("-${var.std_var.env}${local.workspace_suffix}-${local.aws_region_abbreviation}", local.name_replace_regex, "-")
  service_resource_access_action = {
    for k_service, resource_map in local.service_resource_access_action_raw : k_service => {
      for k_resource, action_map in resource_map : k_resource => {
        public_read       = [for action in lookup(action_map, "public_read", []) : "${k_service}:${action}"]
        public_read_write = [for action in distinct(concat(lookup(action_map, "public_read", []), lookup(action_map, "public_write", []))) : "${k_service}:${action}"]
        public_write      = [for action in lookup(action_map, "public_write", []) : "${k_service}:${action}"]
        pull              = [for action in lookup(action_map, "pull", []) : "${k_service}:${action}"]
        push              = [for action in lookup(action_map, "push", []) : "${k_service}:${action}"]
        read              = [for action in distinct(concat(lookup(action_map, "public_read", []), lookup(action_map, "read", []))) : "${k_service}:${action}"]
        read_write        = [for action in distinct(concat(lookup(action_map, "public_read", []), lookup(action_map, "read", []), lookup(action_map, "public_write", []), lookup(action_map, "write", []))) : "${k_service}:${action}"]
        write             = [for action in distinct(concat(lookup(action_map, "public_write", []), lookup(action_map, "write", []))) : "${k_service}:${action}"]
      }
    }
  }
  tags = merge(
    merge(
      {
        Name = local.name_context
      },
      var.tags,
    ),
    {
      application    = var.std_var.app,
      environment    = var.std_var.env,
      "tf.workspace" = local.workspace_is_copy ? local.workspace : "default"
    }
  )
  # A workspace named for an environment selects that environment's state
  # (tf-backend/<env>/...): it is the stack itself, so names take no suffix and the tag
  # keeps the value the resources had before states were split by environment. That holds
  # for standard names and the module's own environment. Any other workspace is a second
  # copy of the stack, named and tagged apart.
  workspace = coalesce(var.workspace, terraform.workspace)
  workspace_is_copy = !contains([
    "default", "com", "common", var.std_var.env,
    "dev", "develop", "development",
    "stg", "stage", "staging",
    "prd", "prod", "production",
  ], local.workspace)
  workspace_suffix = local.workspace_is_copy ? "-${local.workspace}" : ""
}
