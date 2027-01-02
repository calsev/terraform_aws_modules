locals {
  log_delivery_map = {
    for key, domain in local.lx_map : key => domain if domain.logging_bucket_key != null
  }

  # The legacy W3C columns, in file order.
  log_record_fields = [
    "date",
    "time",
    "x-edge-location",
    "sc-bytes",
    "c-ip",
    "cs-method",
    "cs(Host)",
    "cs-uri-stem",
    "sc-status",
    "cs(Referer)",
    "cs(User-Agent)",
    "cs-uri-query",
    "cs(Cookie)",
    "x-edge-result-type",
    "x-edge-request-id",
    "x-host-header",
    "cs-protocol",
    "cs-bytes",
    "time-taken",
    "x-forwarded-for",
    "ssl-protocol",
    "ssl-cipher",
    "x-edge-response-result-type",
    "cs-protocol-version",
    "fle-status",
    "fle-encrypted-fields",
    "c-port",
    "time-to-first-byte",
    "x-edge-detailed-result-type",
    "sc-content-type",
    "sc-content-len",
    "sc-range-start",
    "sc-range-end",
  ]
}

resource "aws_cloudwatch_log_delivery_source" "this_log_source" {
  for_each     = local.log_delivery_map
  region       = "us-east-1"
  log_type     = "ACCESS_LOGS"
  name         = aws_cloudfront_distribution.this_distribution[each.key].id
  resource_arn = aws_cloudfront_distribution.this_distribution[each.key].arn
  tags         = each.value.tags
}

resource "aws_cloudwatch_log_delivery_destination" "this_log_destination" {
  for_each      = local.log_delivery_map
  region        = "us-east-1"
  name          = aws_cloudfront_distribution.this_distribution[each.key].id
  output_format = "w3c"
  tags          = each.value.tags

  delivery_destination_configuration {
    # A bare bucket lets CloudFront choose the default AWSLogs path.
    destination_resource_arn = "arn:${var.std_map.iam_partition}:s3:::${each.value.logging_bucket_name}${each.value.logging_object_prefix == "" ? "" : "/${trimsuffix(each.value.logging_object_prefix, "/")}"}"
  }
}

resource "aws_cloudwatch_log_delivery" "this_log_delivery" {
  for_each                 = local.log_delivery_map
  region                   = "us-east-1"
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.this_log_destination[each.key].arn
  delivery_source_name     = aws_cloudwatch_log_delivery_source.this_log_source[each.key].name
  field_delimiter          = "\t"
  record_fields            = local.log_record_fields
  tags                     = each.value.tags

  lifecycle {
    # AWS refuses S3 ARN changes while a delivery is attached. Create a fresh
    # delivery after the destination update so AWS also recomputes the suffix.
    replace_triggered_by = [
      aws_cloudwatch_log_delivery_destination.this_log_destination[each.key].delivery_destination_configuration[0].destination_resource_arn,
    ]
  }
}
