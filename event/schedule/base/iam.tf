# The role Scheduler assumes to invoke the target. The caller grants what the target
# needs (role_policy_*: invoke a Lambda, start a pipeline, submit a Batch job); the
# module adds sending to the dead-letter queue.
module "schedule_role" {
  source                   = "../../../iam/role/base"
  for_each                 = local.lx_map
  assume_role_service_list = ["scheduler"]
  embedded_role_policy_inline_json_map = {
    queue_dead_letter_write = {
      condition = each.value.dead_letter_queue_enabled
      policy    = each.value.dead_letter_queue_enabled ? jsonencode(module.dead_letter_queue.data[each.key].policy_map["push"].iam_policy_doc) : null
    }
  }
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
