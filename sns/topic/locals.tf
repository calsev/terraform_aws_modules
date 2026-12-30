module "subscription_name_map" {
  source   = "../../name_map"
  name_map = var.subscription_map
  std_map  = var.std_map
}

module "topic_name_map" {
  source   = "../../name_map"
  name_map = local.t2_map
  std_map  = var.std_map
}

locals {
  all_topic_list = sort([
    for k, _ in var.topic_map : k
  ])
  create_policy_map = {
    for k, v in local.tx_map : k => merge(v, {
      sns_topic_name = v.name_effective
    })
  }
  event_sid = {
    access = "write"
    condition_map = {
      source_account = local.source_account_condition
      source_arn = {
        test = "ArnLike"
        value_list = [
          "arn:${var.std_map.iam_partition}:events:${var.std_map.aws_region_name}:${var.std_map.aws_account_id}:rule/*",
        ]
        variable = "aws:SourceArn"
      }
    }
    identifier_list = ["events.amazonaws.com"]
    identifier_type = "Service"
  }
  # Attributes the outputs leave out while they are unset
  output_optional_list = ["dead_letter_queue_arn", "ses_configuration_set_name"]
  output_data = {
    subscription_map = {
      for k, v in local.subscription_map : k => merge({
        for k_attr, v_attr in v : k_attr => v_attr if v_attr != null || !contains(local.output_optional_list, k_attr)
        }, {
        subscription_arn_map = {
          for k_topic in v.k_topic_list : k_topic => aws_sns_topic_subscription.this_sub["${k_topic}-${k}"].arn
        }
      })
    }
    topic_map = {
      for k, v in local.tx_map : k => merge(
        {
          for k_attr, v_attr in v : k_attr => v_attr
          if k_attr != "allow_cloudwatch" && (v_attr != null || !contains(local.output_optional_list, k_attr))
        },
        module.topic_policy.data[k],
        {
          policy_doc = v.has_policy ? module.resource_policy[k].iam_policy_doc : null
          topic_arn  = aws_sns_topic.this_topic[k].arn
        },
      )
    }
  }
  s1_map = {
    for k, v in var.subscription_map : k => merge(v, module.subscription_name_map.data[k], {
      confirmation_timeout_min = v.confirmation_timeout_min == null ? var.subscription_confirmation_timeout_min_default : v.confirmation_timeout_min
      endpoint                 = v.endpoint == null ? k : v.endpoint
      endpoint_auto_confirms   = v.endpoint_auto_confirms == null ? var.subscription_endpoint_auto_confirms_default : v.endpoint_auto_confirms
      k_topic_list             = v.k_topic_list == null ? var.subscription_k_topic_list_default == null ? local.all_topic_list : var.subscription_k_topic_list_default : v.k_topic_list
      protocol                 = v.protocol == null ? var.subscription_protocol_default : v.protocol
      raw_message_delivery     = v.raw_message_delivery == null ? var.subscription_raw_message_delivery_default : v.raw_message_delivery
    })
  }
  source_account_condition = {
    test       = "StringEquals"
    value_list = [var.std_map.aws_account_id]
    variable   = "aws:SourceAccount" # SourceOwner does not work
  }
  subscription_flattened_list = flatten([
    for k, v in local.subscription_map : [
      for k_topic in v.k_topic_list : merge(v, {
        k_topic              = k_topic
        k_topic_subscription = "${k_topic}-${k}"
      })
    ]
  ])
  subscription_flattened_map = {
    for v in local.subscription_flattened_list : v.k_topic_subscription => v
  }
  subscription_map = {
    for k, v in var.subscription_map : k => merge(local.s1_map[k])
  }
  t1_map = {
    for k, v in var.topic_map : k => merge(v, {
      allow_events = v.allow_events == null ? var.topic_allow_events_default : v.allow_events
      is_fifo      = v.is_fifo == null ? var.topic_is_fifo_default : v.is_fifo
    })
  }
  t2_map = {
    for k, v in var.topic_map : k => {
      has_policy  = v.allow_cloudwatch || local.t1_map[k].allow_events || v.ses_configuration_set_name != null
      name_suffix = local.t1_map[k].is_fifo ? ".fifo" : ""
    }
  }
  t3_map = {
    for k, v in var.topic_map : k => merge(module.topic_name_map.data[k], {
      enable_content_based_deduplication = v.enable_content_based_deduplication == null ? var.topic_enable_content_based_deduplication_default : v.enable_content_based_deduplication
      kms_key                            = local.t1_map[k].allow_events ? null : v.kms_key == null ? var.topic_kms_key_default : v.kms_key
      signature_version                  = v.signature_version == null ? var.topic_signature_version_default : v.signature_version
    })
  }
  tx_map = {
    for k, v in var.topic_map : k => merge(local.t1_map[k], local.t2_map[k], local.t3_map[k])
  }
  topic_policy_map = {
    for k, v in local.tx_map : k => v if v.has_policy
  }
}
