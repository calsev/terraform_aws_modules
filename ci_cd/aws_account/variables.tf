variable "bucket_lifecycle_expiration_days" {
  type    = number
  default = 7
}

variable "bucket_notification_enable_event_bridge" {
  type        = bool
  default     = true
  description = "Required by AWS Backup S3 continuous backup (data/admin plan); AWS Backup enables this out of band."
}

variable "log_public_enabled" {
  type        = bool
  default     = false
  description = "If true, a public log group will be created"
}

variable "log_retention_days" {
  type    = number
  default = 7
}

variable "build_basic_code_star_connection" {
  type = object({
    connection_arn = string
    policy_map = map(object({
      iam_policy_arn = string
    }))
  })
  default     = null
  description = "The source connection the basic build role may use, so builds on it can clone a CODEBUILD_CLONE_REF source. Pass the connection's data from ci_cd/remote/account."
}

variable "bucket_log_target_bucket_name_default" {
  type    = string
  default = null
}

variable "server_type_to_secret" {
  type = map(object({
    secret_key     = optional(string)
    ssm_param_name = optional(string)
    sm_secret_name = optional(string)
  }))
  description = "Only one credential is allowed per server type per region. Sever types are BITBUCKET, GITHUB, GITHUB_ENTERPRISE. Token for github can be created at https://github.com/settings/tokens. The token must have permission repo, repo:status, admin:repo_hook. See https://docs.aws.amazon.com/codebuild/latest/userguide/access-tokens.html"
  validation {
    condition     = alltrue([for v in values(var.server_type_to_secret) : (v.ssm_param_name == null) != (v.sm_secret_name == null)])
    error_message = "Exactly one of ssm_param_name and sm_secret_name is required"
  }
}

variable "std_map" {
  type = object({
    access_title_map               = map(string)
    aws_account_id                 = string
    aws_region_name                = string
    config_name                    = string
    env                            = string
    iam_partition                  = string
    name_replace_regex             = string
    resource_name_prefix           = string
    resource_name_suffix           = string
    service_resource_access_action = map(map(map(list(string))))
    tags                           = map(string)
  })
}
