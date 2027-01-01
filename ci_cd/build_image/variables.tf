variable "ci_cd_account_data" {
  type = object({
    bucket = object({
      name_effective = string
      policy = object({
        policy_map = map(object({
          iam_policy_arn = string
        }))
      })
    })
    code_star = object({
      connection = map(object({
        connection_arn = string
        policy_map = map(object({
          iam_policy_arn = string
        }))
      }))
    })
    log = object({
      log_group_name = string
      policy_map = map(object({
        iam_policy_arn = string
      }))
    })
    log_public = optional(object({ # Must be provided if any of the projects allow public access
      policy_map = map(object({
        iam_policy_arn = string
      }))
      log_group_name = string
    }))
    policy = object({
      vpc_net = object({
        iam_policy_arn = string
      })
    })
    role = object({
      build = object({
        basic = object({
          iam_role_arn = string
        })
      })
      deploy = object({
        ecs = object({
          iam_role_arn = string
        })
      })
    })
  })
}

variable "ecr_data_map" {
  type = map(object({
    policy_map = map(object({
      iam_policy_arn = string
    }))
    repo_url = string
  }))
}

variable "repo_map" {
  type = map(object({
    code_star_connection_key        = optional(string)
    build_environment_size          = optional(string)       # e.g. small, medium, large
    export_deploy_digest            = optional(bool, false)  # Use this module's manifest spec, not the commit's: see image_manifest_deploy.yml
    image_build_arch_list           = optional(list(string)) # Keep both arches unless one cannot work; see build_image_build_arch_list_default
    image_docker_context_path       = optional(string)       # See build_image_docker_context_path_default
    image_ecr_repo_key              = optional(string)
    image_environment_key_arch      = optional(string)
    image_environment_key_repo_url  = optional(string)
    image_environment_key_prefix    = optional(string)
    image_environment_key_tag       = optional(string)
    image_environment_variable_list = optional(list(string))
    image_tag_base                  = optional(string)
    name_append                     = optional(string)
    name_include_app_fields         = optional(bool)
    name_infix                      = optional(bool)
    name_prefix                     = optional(string)
    name_prepend                    = optional(string)
    name_suffix                     = optional(string)
    role_policy_attach_arn_map      = optional(map(string))
    role_policy_create_json_map     = optional(map(string))
    role_policy_inline_json_map     = optional(map(string))
    role_policy_managed_name_map    = optional(map(string))
    role_path                       = optional(string)
    source_build_spec_image         = optional(string)
    source_build_spec_manifest      = optional(string)
    vpc_access                      = optional(bool)
    vpc_az_key_list                 = optional(list(string))
    vpc_key                         = optional(string)
    vpc_security_group_key_list     = optional(list(string))
    vpc_segment_key                 = optional(string)
  }))
}

variable "build_code_star_connection_key_default" {
  type    = string
  default = null
}

variable "build_environment_size_default" {
  type    = string
  default = "small"
  validation {
    condition     = contains(["small", "medium", "large", "xlarge", "2xlarge"], var.build_environment_size_default)
    error_message = "Invalid environment size"
  }
}

variable "build_environment_variable_map_default" {
  type = map(object({
    type  = string
    value = string
  }))
  default = {}
}

variable "build_image_build_arch_list_default" {
  type = list(string)
  default = [
    "amd",
    "arm",
  ]
  description = "Build both arches by default. ECS mostly runs arm (Graviton) while local and CI builds mostly run amd, so building both catches arch-specific bugs before a deploy and keeps layer caches warm on both. Pin one arch only for an image that cannot be built or run on the other, such as a GPU/CUDA image or an amd-only upstream base, and comment why at the pin."
  validation {
    condition     = length(setsubtract(toset(var.build_image_build_arch_list_default), toset(["amd", "arm"]))) == 0
    error_message = "Invalid architectures"
  }
}

variable "build_image_docker_context_path_default" {
  type        = string
  default     = null
  description = "The directory, relative to the root of the repo, that holds the Dockerfile and its build context. If set, the pipeline builds and publishes the image with the module's own build specs, and every build spec input is ignored. If null, the repo must provide the specs."
}

variable "build_image_ecr_repo_key_default" {
  type    = string
  default = null
}

variable "build_image_environment_key_arch_default" {
  type        = string
  default     = "ARCH"
  description = "Prepended by image_environment_key_prefix"
}

variable "build_image_environment_key_repo_url_default" {
  type        = string
  default     = "REPO_URL"
  description = "Prepended by image_environment_key_prefix"
}

variable "build_image_environment_key_prefix_default" {
  type        = string
  default     = ""
  description = "Prepended to all other environment keys"
}

variable "build_image_environment_key_tag_default" {
  type        = string
  default     = "TAG"
  description = "Prepended by image_environment_key_prefix"
}

variable "build_image_environment_variable_list_default" {
  type        = list(string)
  default     = []
  description = "Environment to be passed through from pipeline variables - variable.EXAMPLE will be mapped to the environment as EXAMPLE."
}

variable "build_image_tag_base_default" {
  type        = string
  default     = "latest"
  description = "The tag of the final manifest. Each arch-specific image tag will have the arch appended"
}

variable "build_source_build_spec_image_default" {
  type    = string
  default = null
}

variable "build_source_build_spec_manifest_default" {
  type    = string
  default = null
}

variable "build_vpc_access_default" {
  type    = bool
  default = true
}

variable "name_append_default" {
  type        = string
  default     = ""
  description = "Appended after key"
}

variable "name_include_app_fields_default" {
  type        = bool
  default     = true
  description = "If true, standard project context will be prefixed to the name. Ignored if not name_infix."
}

variable "name_infix_default" {
  type        = bool
  default     = true
  description = "If true, standard project prefix and resource suffix will be added to the name"
}

variable "name_prefix_default" {
  type        = string
  default     = ""
  description = "Prepended before context prefix"
}

variable "name_prepend_default" {
  type        = string
  default     = ""
  description = "Prepended before key"
}

# tflint-ignore: terraform_unused_declarations
variable "name_regex_allow_list" {
  type        = list(string)
  default     = []
  description = "By default, all punctuation is replaced by -"
}

variable "name_suffix_default" {
  type        = string
  default     = ""
  description = "Appended after context suffix"
}

variable "role_policy_attach_arn_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_create_json_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_inline_json_map_default" {
  type    = map(string)
  default = {}
}

variable "role_policy_managed_name_map_default" {
  type        = map(string)
  default     = {}
  description = "The short identifier of the managed policy, the part after 'arn:<iam_partition>:iam::aws:policy/'"
}

variable "role_path_default" {
  type    = string
  default = null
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

variable "vpc_az_key_list_default" {
  type = list(string)
  default = [
    "a",
    "b",
  ]
}

variable "vpc_data_map" {
  type = map(object({
    name_simple           = string
    security_group_id_map = map(string)
    segment_map = map(object({
      route_public  = bool
      subnet_id_map = map(string)
      subnet_map = map(object({
        availability_zone_name = string
      }))
    }))
    vpc_assign_ipv6_cidr = bool
    vpc_cidr_block       = string
    vpc_id               = string
    vpc_ipv6_cidr_block  = string
  }))
  default     = null
  description = "Must be provided if any build is configured in a VPC"
}

variable "vpc_key_default" {
  type    = string
  default = null
}

variable "vpc_security_group_key_list_default" {
  type = list(string)
  default = [
    "world_all_out",
  ]
}

variable "vpc_segment_key_default" {
  type    = string
  default = "internal"
}
