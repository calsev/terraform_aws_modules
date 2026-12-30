output "data" {
  value = local.output_data
}

output "iam_role_arn" {
  value       = aws_iam_role.this_iam_role.arn
  description = "The role's ARN, once its policies are in place: for a service that checks the role's permissions when it is given the role. data does not wait for them."
  depends_on = [
    aws_iam_role_policies_exclusive.inline_policies,
    aws_iam_role_policy_attachments_exclusive.managed_policies,
  ]
}
