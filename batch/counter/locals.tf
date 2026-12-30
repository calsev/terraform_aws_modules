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

locals {
  l0_map = {
    for k, v in var.counter_map : k => v
  }
  lx_map = {
    for k, v in local.l0_map : k => merge(v, module.name_map.data[k], {
      total = v.total == null ? var.counter_total_default : v.total
    })
  }
  output_data = {
    for k, v in local.lx_map : k => merge(v, {
      arn  = awscc_batch_consumable_resource.this_counter[k].consumable_resource_arn
      name = v.name_effective
    })
  }
}
