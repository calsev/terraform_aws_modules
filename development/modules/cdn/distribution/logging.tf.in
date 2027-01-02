resource "aws_cloudwatch_log_delivery_source" "this_log_source" {
  for_each     = local.create_log_map
  region       = "us-east-1"
  log_type     = "ACCESS_LOGS"
  name         = aws_cloudfront_distribution.this_distribution[each.key].id
  resource_arn = aws_cloudfront_distribution.this_distribution[each.key].arn
  tags         = each.value.tags
}

resource "aws_cloudwatch_log_delivery_destination" "this_log_destination" {
  for_each      = local.create_log_map
  region        = "us-east-1"
  name          = aws_cloudfront_distribution.this_distribution[each.key].id
  output_format = "w3c"
  tags          = each.value.tags

  delivery_destination_configuration {
    # Without a prefix, CloudFront delivers under AWSLogs/<account-id>/CloudFront/.
    destination_resource_arn = join("/", compact([
      "arn:${var.std_map.iam_partition}:s3:::${each.value.logging_bucket_name}",
      trimsuffix(each.value.logging_object_prefix, "/"),
    ]))
  }
}

resource "aws_cloudwatch_log_delivery" "this_log_delivery" {
  for_each                 = local.create_log_map
  region                   = "us-east-1"
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.this_log_destination[each.key].arn
  delivery_source_name     = aws_cloudwatch_log_delivery_source.this_log_source[each.key].name
  field_delimiter          = "\t"
  record_fields            = local.log_record_field_list
  tags                     = each.value.tags

  lifecycle {
    # AWS refuses S3 ARN changes while a delivery is attached. Create a fresh
    # delivery after the destination update so AWS also recomputes the suffix.
    replace_triggered_by = [
      aws_cloudwatch_log_delivery_destination.this_log_destination[each.key].delivery_destination_configuration[0].destination_resource_arn,
    ]
  }
}
