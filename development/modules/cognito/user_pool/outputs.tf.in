output "data" {
  value = local.output_data
}

output "lambda_config" {
  value       = { for k, v in aws_cognito_user_pool.this_pool : k => v.lambda_config }
  description = "The planned lambda_config of each pool, for tests; no stack reads it"
}
