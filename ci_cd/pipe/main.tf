resource "aws_codepipeline" "this_pipeline" {
  for_each = local.lx_map
  artifact_store {
    encryption_key {
      id   = each.value.source_artifact_encryption_key
      type = "KMS"
    }
    location = each.value.source_bucket
    region   = null # Only supported for cross-region
    type     = "S3"
  }
  execution_mode = each.value.execution_mode
  role_arn       = each.value.iam_role_arn
  name           = each.value.name_effective
  pipeline_type  = each.value.pipeline_type
  stage {
    action {
      category = "Source"
      name     = "Source"
      configuration = {
        BranchName           = each.value.source_branch
        ConnectionArn        = each.value.connection_arn
        DetectChanges        = each.value.source_detect_changes
        FullRepositoryId     = each.value.source_repository_id
        OutputArtifactFormat = each.value.source_artifact_format
      }
      input_artifacts = []
      output_artifacts = [
        "SourceArtifact",
      ]
      owner     = "AWS"
      namespace = "SourceSource"
      region    = var.std_map.aws_region_name
      provider  = "CodeStarSourceConnection"
      run_order = 1
      version   = "1"
    }
    # before_entry
    name = "Source"
    # on_failure
    # on_success
  }
  dynamic "stage" {
    for_each = each.value.stage_list
    content {
      dynamic "action" {
        # CodePipeline returns actions in run order. Terraform iterates map keys
        # lexically, so pad the order (1-999) and break ties by action name.
        for_each = {
          for name, action in stage.value.action_map : format("%03d:%s", action.run_order, name) => action
        }
        content {
          category         = action.value.category
          configuration    = action.value.configuration
          input_artifacts  = action.value.input_artifact_list
          name             = action.value.name
          output_artifacts = action.value.output_artifact_list
          owner            = action.value.owner
          namespace        = action.value.category == "Approval" ? null : "${stage.value.name}${action.value.name}" # An approval produces no variables
          provider         = action.value.provider
          region           = var.std_map.aws_region_name
          role_arn         = action.value.iam_role_arn
          run_order        = action.value.run_order
          version          = action.value.version
        }
      }
      # before_entry
      name = stage.value.name
      # on_failure
      # on_success
    }
  }
  tags = each.value.tags
  dynamic "trigger" {
    for_each = each.value.has_trigger ? { this = {} } : {}
    content {
      provider_type = "CodeStarSourceConnection"
      git_configuration {
        dynamic "pull_request" {
          for_each = length(each.value.trigger_pull_request_event_list) > 0 ? { this = {} } : {}
          content {
            branches {
              excludes = null                       # TRIGGER
              includes = [each.value.source_branch] # TRIGGER
            }
            events = each.value.trigger_pull_request_event_list
            file_paths {
              excludes = null # TRIGGER
              includes = null # TRIGGER
            }
          }
        }
        dynamic "push" {
          for_each = each.value.source_detect_changes ? { this = {} } : {}
          content {
            branches {
              excludes = null                       # TRIGGER
              includes = [each.value.source_branch] # TRIGGER
            }
            # Only with a path to filter: the provider sends an empty block as an empty
            # filter, which UpdatePipeline refuses ("The trigger configuration for the
            # source action is not valid"), so a pipeline could not drop its filter
            dynamic "file_paths" {
              for_each = length(concat(coalesce(each.value.trigger_push_file_path_exclude_list, []), coalesce(each.value.trigger_push_file_path_list, []))) > 0 ? { this = {} } : {}
              content {
                excludes = each.value.trigger_push_file_path_exclude_list # TRIGGER
                includes = each.value.trigger_push_file_path_list         # TRIGGER
              }
            }
            tags {
              excludes = null # TRIGGER
              includes = null # TRIGGER
            }
          }
        }
        source_action_name = "Source"
      }
    }
  }
  dynamic "variable" {
    for_each = each.value.variable_map
    content {
      name          = variable.key
      default_value = variable.value
    }
  }
}

module "webhook_secret" {
  source                     = "../../secret/random"
  policy_access_list_default = []
  secret_is_param_default    = var.pipe_webhook_secret_is_param_default
  secret_map                 = local.create_secret_map
  std_map                    = var.std_map
}

resource "aws_codepipeline_webhook" "this_pipe_webhook" {
  for_each       = local.create_webhook_map
  authentication = "GITHUB_HMAC" # TODO: Other providers
  authentication_configuration {
    allowed_ip_range = null
    secret_token     = module.webhook_secret.secret_map[each.value.k_secret]
  }
  dynamic "filter" {
    for_each = each.value.webhook_filter_map_final
    content {
      json_path    = filter.value.json_path
      match_equals = filter.value.match_equals
    }
  }
  lifecycle {
    ignore_changes = [
      authentication_configuration[0].secret_token, # This is causing re-creation on every update
      tags,                                         # These disappear
    ]
  }
  name            = each.value.name_effective
  tags            = each.value.tags
  target_action   = "Source"
  target_pipeline = aws_codepipeline.this_pipeline[each.value.k_pipe].name
}
