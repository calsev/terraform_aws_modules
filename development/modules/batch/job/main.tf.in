resource "aws_batch_job_definition" "this_job" {
  for_each              = local.create_job_map_aws
  name                  = each.value.name_effective
  container_properties  = jsonencode(each.value.container_properties)
  parameters            = each.value.parameter_map
  platform_capabilities = each.value.platform_capability_list
  propagate_tags        = true
  dynamic "retry_strategy" {
    for_each = each.value.retry_attempts == null ? {} : { this = each.value.retry_attempts }
    content {
      attempts = retry_strategy.value
    }
  }
  tags = each.value.tags
  dynamic "timeout" {
    for_each = each.value.timeout_seconds == null ? {} : { this = each.value.timeout_seconds }
    content {
      attempt_duration_seconds = timeout.value
    }
  }
  type = "container"
}

# Each job's own counter (counter_total), named like the job.
module "counter" {
  source = "../counter"
  counter_map = {
    for k, v in local.lx_map : k => {
      total = v.counter_total
    } if v.counter_total != null
  }
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_regex_allow_list           = var.name_regex_allow_list
  name_suffix_default             = var.name_suffix_default
  std_map                         = var.std_map
}

# hashicorp/aws (6.73.0) has no consumableResourceProperties on aws_batch_job_definition,
# so a job that holds counters is defined through awscc. When hashicorp/aws supports it,
# move these jobs back to aws_batch_job_definition and drop awscc from this module.
resource "awscc_batch_job_definition" "this_job" {
  for_each = local.create_job_map_awscc
  consumable_resource_properties = {
    consumable_resource_list = [
      for k_res, v_res in each.value.consumable_resource_map : {
        consumable_resource = v_res.arn
        quantity            = v_res.quantity
      }
    ]
  }
  container_properties  = each.value.container_properties_awscc
  job_definition_name   = each.value.name_effective
  parameters            = each.value.parameter_map
  platform_capabilities = each.value.platform_capability_list
  propagate_tags        = true
  retry_strategy        = each.value.retry_attempts == null ? null : { attempts = each.value.retry_attempts }
  tags                  = each.value.tags
  timeout               = each.value.timeout_seconds == null ? null : { attempt_duration_seconds = each.value.timeout_seconds }
  type                  = "container"

  lifecycle {
    precondition {
      condition     = each.value.counter_total == null ? true : !contains(keys(local.lx_map[each.key].consumable_resource_map), local.counter_key_own)
      error_message = "consumable_resource_map key \"own\" is reserved when counter_total is set; rename the shared counter key."
    }
  }

  # A job that gains a counter moves here from aws_batch_job_definition under the same
  # name. Destroying the aws resource deregisters every active revision of that name,
  # so without this the new awscc revision, registered first, is deregistered too and
  # the job has no active revision. This orders that destroy first, leaving the job
  # without an active revision only for the seconds between the two steps.
  #
  # A job that drops its last counter moves back the other way, and that is not
  # safe in one apply: Terraform creates the aws revision first, and the awscc
  # delete (Cloud Control, by name) then deregisters that newest revision, leaving
  # only the old awscc one, which still holds the counters (seen 2026-11-17). Instead,
  # `terraform state rm` the job's awscc_batch_job_definition, apply (registering
  # the aws revision), then deregister the old awscc revision with
  # `aws batch deregister-job-definition`.
  depends_on = [aws_batch_job_definition.this_job]
}

# Cloud Control can return the preceding revision's ARN from an update even
# though Batch has registered a new active revision. Read it after the update
# for callers that explicitly need to bind to the latest revision.
data "aws_batch_job_definition" "latest" {
  for_each = local.create_job_map_awscc
  name     = each.value.name_effective
  status   = "ACTIVE"

  depends_on = [awscc_batch_job_definition.this_job]
}
