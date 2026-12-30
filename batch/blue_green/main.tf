
# Blue/green shared Batch compute: per queue key, one CE per enabled slot (blue,
# green), keyed <key>_<slot>, behind one stable job queue that targets the active
# slot's CE. Both slots of a queue have its one instance type, so a slot switch
# never changes job sizing. Each slot has its own pinned AMI and can override
# allocation, detailed monitoring and CloudWatch agent startup.
#
# Invariant, not enforced (Terraform cannot see the previous apply's values): never
# change the AMI or an override of a slot that is active before or after
# the apply. Each change replaces its CE, so update only a drained standby and
# switch the queue in a later apply. Changing a queue's instance_type replaces
# both its CEs: add a new queue key instead.
module "compute" {
  source                                         = "../compute"
  compute_instance_allocation_strategy_default   = var.compute_instance_allocation_strategy_default
  compute_instance_allocation_type_default       = var.compute_instance_allocation_type_default
  compute_instance_storage_gib_default           = var.compute_instance_storage_gib_default
  compute_key_pair_key_default                   = var.compute_key_pair_key_default
  compute_max_instances_default                  = var.compute_max_instances_default
  compute_min_instances_default                  = var.compute_min_instances_default
  compute_placement_group_id_default             = var.compute_placement_group_id_default
  compute_update_job_termination_enabled_default = var.compute_update_job_termination_enabled_default
  compute_update_job_timeout_minutes_default     = var.compute_update_job_timeout_minutes_default
  compute_user_data_command_list_default         = var.compute_user_data_command_list_default
  compute_job_queue_enabled_default              = false
  compute_map                                    = local.compute_map
  iam_data                                       = var.iam_data
  monitor_data                                   = var.monitor_data
  name_append_default                            = var.name_append_default
  name_include_app_fields_default                = var.name_include_app_fields_default
  name_infix_default                             = var.name_infix_default
  name_prefix_default                            = var.name_prefix_default
  name_prepend_default                           = var.name_prepend_default
  name_suffix_default                            = var.name_suffix_default
  std_map                                        = var.std_map
  vpc_az_key_list_default                        = var.vpc_az_key_list_default
  vpc_data_map                                   = var.vpc_data_map
  vpc_key_default                                = var.vpc_key_default
  vpc_security_group_key_list_default            = var.vpc_security_group_key_list_default
  vpc_segment_key_default                        = var.vpc_segment_key_default
}

module "queue" {
  source                          = "../queue"
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_suffix_default             = var.name_suffix_default
  queue_map = {
    for k, v in local.l1_map : k => {
      compute_environment_arn = module.compute.data[v.compute_key_active].batch_compute_environment_arn
    }
  }
  std_map = var.std_map
}
