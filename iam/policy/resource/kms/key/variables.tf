variable "allow_cloudtrail" {
  type    = bool
  default = true
}

variable "allow_cognito" {
  type    = bool
  default = true
}

variable "allow_iam_delegation" {
  type    = bool
  default = true
}

variable "key_id" {
  type = string
}

variable "policy_create" {
  type    = bool
  default = true
}

variable "ses_sns_topic_arn" {
  type        = string
  default     = null
  description = "SNS topic SES may use this key for, known at plan time"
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
