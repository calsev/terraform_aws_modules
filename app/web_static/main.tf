module "cdn" {
  source                                                               = "../../cdn/distribution"
  bucket_log_target_bucket_name_default                                = var.bucket_log_target_bucket_name_default
  bucket_notification_enable_event_bridge_default                      = var.bucket_notification_enable_event_bridge_default
  bucket_website_error_document_default                                = var.bucket_website_error_document_default
  bucket_website_index_document_default                                = var.bucket_website_index_document_default
  cdn_global_data                                                      = var.cdn_global_data
  domain_dns_alias_enabled_default                                     = var.domain_dns_alias_enabled_default
  domain_dns_alias_san_list_default                                    = var.domain_dns_alias_san_list_default
  domain_dns_from_zone_key_default                                     = var.domain_dns_from_zone_key_default
  domain_error_response_map_default                                    = var.domain_error_response_map_default
  domain_logging_bucket_key_default                                    = var.domain_logging_bucket_key_default
  domain_logging_include_cookies_default                               = var.domain_logging_include_cookies_default
  domain_logging_object_prefix_default                                 = var.domain_logging_object_prefix_default
  domain_map                                                           = local.lx_map
  domain_origin_dns_enabled_default                                    = var.domain_origin_dns_enabled_default
  domain_response_security_header_content_policy_origin_map_default    = var.domain_response_security_header_content_policy_origin_map_default
  domain_response_security_header_content_override_default             = var.domain_response_security_header_content_override_default
  domain_response_security_header_content_type_override_default        = var.domain_response_security_header_content_type_override_default
  domain_response_security_header_frame_option_default                 = var.domain_response_security_header_frame_option_default
  domain_response_security_header_frame_override_default               = var.domain_response_security_header_frame_override_default
  domain_response_security_header_referrer_override_default            = var.domain_response_security_header_referrer_override_default
  domain_response_security_header_referrer_policy_default              = var.domain_response_security_header_referrer_policy_default
  domain_response_security_header_transport_max_age_seconds_default    = var.domain_response_security_header_transport_max_age_seconds_default
  domain_response_security_header_transport_include_subdomains_default = var.domain_response_security_header_transport_include_subdomains_default
  domain_response_security_header_transport_override_default           = var.domain_response_security_header_transport_override_default
  domain_response_security_header_transport_preload_default            = var.domain_response_security_header_transport_preload_default
  dns_data                                                             = var.dns_data
  name_append_default                                                  = var.name_append_default
  name_include_app_fields_default                                      = var.name_include_app_fields_default
  name_infix_default                                                   = var.name_infix_default
  name_prefix_default                                                  = var.name_prefix_default
  name_prepend_default                                                 = var.name_prepend_default
  name_suffix_default                                                  = var.name_suffix_default
  s3_data_map                                                          = var.s3_data_map
  std_map                                                              = var.std_map
}

module "apply_gate" {
  source  = "../../ci_cd/apply_gate"
  std_map = var.std_map
}

module "code_build" {
  source                          = "../../ci_cd/build"
  build_environment_type_default  = var.build_environment_type_default
  ci_cd_account_data              = var.ci_cd_account_data
  name_append_default             = var.name_append_default
  name_include_app_fields_default = var.name_include_app_fields_default
  name_infix_default              = var.name_infix_default
  name_prefix_default             = var.name_prefix_default
  name_prepend_default            = var.name_prepend_default
  name_suffix_default             = var.name_suffix_default
  repo_map                        = local.create_build_map
  std_map                         = var.std_map
}

module "pipe" {
  source                                       = "../../ci_cd/pipe_stack"
  ci_cd_account_data                           = var.ci_cd_account_data
  ci_cd_build_data_map                         = var.ci_cd_build_data_map
  ci_cd_deploy_data_map                        = module.code_build.data
  name_append_default                          = var.name_append_default
  name_include_app_fields_default              = var.name_include_app_fields_default
  name_infix_default                           = var.name_infix_default
  name_prefix_default                          = var.name_prefix_default
  name_prepend_default                         = var.name_prepend_default
  name_suffix_default                          = var.name_suffix_default
  pipe_map                                     = local.create_pipe_map
  pipe_source_branch_default                   = var.pipe_source_branch_default
  pipe_source_code_star_connection_key_default = var.pipe_source_code_star_connection_key_default
  pipe_source_repository_id_default            = var.pipe_source_repository_id_default
  pipe_webhook_secret_is_param_default         = var.pipe_webhook_secret_is_param_default
  std_map                                      = var.std_map
}
