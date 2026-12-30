
locals {
  compute_key_map = {
    for k, _ in var.queue_map : k => {
      for slot in var.slot_enabled_list : slot => "${k}_${slot}"
    }
  }
  compute_map = merge([
    for k, v in local.l1_map : {
      for slot in var.slot_enabled_list : local.compute_key_map[k][slot] => {
        instance_storage_gib             = v.instance_storage_gib
        key_pair_key                     = v.key_pair_key
        max_instances                    = v.max_instances
        min_instances                    = v.min_instances
        placement_group_id               = v.placement_group_id
        update_job_termination_enabled   = v.update_job_termination_enabled
        update_job_timeout_minutes       = v.update_job_timeout_minutes
        user_data_command_list           = v.user_data_command_list
        vpc_az_key_list                  = v.vpc_az_key_list
        vpc_key                          = v.vpc_key
        vpc_security_group_key_list      = v.vpc_security_group_key_list
        vpc_segment_key                  = v.vpc_segment_key
        cloudwatch_agent_metrics_enabled = var.cloudwatch_agent_metrics_enabled_by_slot[slot]
        image_id                         = v.image_id[slot]
        instance_allocation_strategy     = try(var.instance_allocation_by_slot[slot].strategy, v.instance_allocation_strategy)
        instance_allocation_type         = try(var.instance_allocation_by_slot[slot].type, v.instance_allocation_type)
        instance_type                    = v.instance_type
        monitoring_advanced_enabled      = var.monitoring_advanced_enabled_by_slot[slot]
      }
    }
  ]...)
  l1_map = {
    for k, v in var.queue_map : k => merge(v, {
      compute_key_active = "${k}_${v.slot_active == null ? var.slot_active_default : v.slot_active}"
      image_id = {
        blue  = v.image_id_blue == null ? var.image_id_blue_default : v.image_id_blue
        green = v.image_id_green == null ? var.image_id_green_default : v.image_id_green
      }
      slot_active = v.slot_active == null ? var.slot_active_default : v.slot_active
    })
  }
  output_data = {
    compute = module.compute.data
    queue   = module.queue.data
    # Per queue, what a job module's batch_cluster_data takes: the active CE's data
    # (instance sizing, batch_compute_environment_arn), then the queue's
    # (batch_job_queue_arn, name), then the slot state.
    queue_map = {
      for k, v in local.l1_map : k => merge(
        module.compute.data[v.compute_key_active],
        module.queue.data[k],
        {
          compute_key_active = v.compute_key_active
          compute_key_map    = local.compute_key_map[k]
          slot_active        = v.slot_active
        },
      )
    }
  }
}
