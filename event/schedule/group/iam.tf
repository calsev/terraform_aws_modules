# The role that the application's schedules in the group pass to Scheduler as their
# target role. The caller grants what those targets need (role_policy_*); the
# application needs iam:PassRole on it, and scheduler:CreateSchedule in the group.
module "schedule_role" {
  source                               = "../../../iam/role/base"
  for_each                             = local.create_role_map
  assume_role_service_list             = ["scheduler"]
  map_policy                           = each.value
  name                                 = each.key
  role_policy_attach_arn_map_default   = var.role_policy_attach_arn_map_default
  role_policy_create_json_map_default  = var.role_policy_create_json_map_default
  role_policy_inline_json_map_default  = var.role_policy_inline_json_map_default
  role_policy_managed_name_map_default = var.role_policy_managed_name_map_default
  role_path_default                    = var.role_path_default
  name_append_default                  = var.name_append_default
  name_include_app_fields_default      = var.name_include_app_fields_default
  name_infix_default                   = var.name_infix_default
  name_prefix_default                  = var.name_prefix_default
  name_prepend_default                 = var.name_prepend_default
  name_suffix_default                  = var.name_suffix_default
  std_map                              = var.std_map
}
