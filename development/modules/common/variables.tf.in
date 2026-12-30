variable "std_var" {
  type = object({
    app             = string
    aws_account_id  = optional(string)
    aws_region_name = string
    env             = string
    iam_partition   = optional(string)
  })
}

variable "tags" {
  type = map(string)
  default = {
  }
}

variable "workspace" {
  default     = null
  description = "The workspace the names and tags are for. Null, the default, means terraform.workspace; the module's tests set it, since a test cannot choose its workspace."
  type        = string
}
