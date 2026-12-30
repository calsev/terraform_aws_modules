output "data" {
  value = local.output_data
}

# The rendered cloud-init user data, for module tests to parse: callers' commands can carry
# secrets, so it is sensitive and never part of data.
output "user_data_map" {
  value     = local.user_data_map
  sensitive = true
}
