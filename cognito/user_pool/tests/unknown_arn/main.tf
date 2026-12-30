# Test fixture: plans the user pool module with trigger ARNs that are unknown at plan
# time, as when a trigger's Lambda is created in the same apply.

# Stands in for a Lambda created in the same apply. Its output is unknown at plan time,
# with no refinement that it is non-null, like aws_lambda_function.arn. (A string
# template such as "arn:...:${id}" would be refined as non-null and hide the bug.)
resource "terraform_data" "new_lambda" {
  input = "arn:aws:lambda:us-east-1:123456789012:function:new"
}

locals {
  unknown_arn = terraform_data.new_lambda.output
  pool_map = {
    for k, v in var.pool_map : k => merge(v, lookup(v, "lambda_trigger_map", null) == null ? {} : {
      lambda_trigger_map = {
        for k_trigger, arn in v.lambda_trigger_map : k_trigger => arn == "unknown" ? local.unknown_arn : arn
      }
    })
  }
}

module "user_pool" {
  source                               = "../.."
  cdn_global_data                      = { domain_cert_map = {} }
  dns_data                             = { domain_to_dns_zone_map = {}, domain_to_sd_zone_map = {}, region_domain_cert_map = {} }
  pool_email_from_display_name_default = "Test"
  pool_log_map_default                 = { auth = { firehose_stream_arn = "arn:aws:firehose:us-east-1:123456789012:deliverystream/test", log_level = "INFO" } } # CloudWatch log groups need the real std_map access actions
  pool_lambda_trigger_map_default      = var.pool_lambda_trigger_map_default
  pool_map                             = local.pool_map
  std_map                              = var.std_map
}
