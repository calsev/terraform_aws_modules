output "data" {
  value = local.output_data
}

output "aws_service_names" {
  value = toset([for role in aws_iam_service_linked_role.this_role : role.aws_service_name])
}
