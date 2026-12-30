module "name_map" {
  source   = "../../name_map"
  for_each = var.std_map_map
  name_map = {
    (local.name_key)             = {}
    (local.name_key_dead_letter) = {}
  }
  std_map = each.value.std_map
}

locals {
  arn_map = {
    for env, v in var.std_map_map : env => {
      dead_letter_queue = "arn:${v.std_map.iam_partition}:sqs:${v.std_map.aws_region_name}:${v.std_map.aws_account_id}:${module.name_map[env].data[local.name_key_dead_letter].name_effective}"
      queue             = "arn:${v.std_map.iam_partition}:sqs:${v.std_map.aws_region_name}:${v.std_map.aws_account_id}:${module.name_map[env].data[local.name_key].name_effective}"
      topic             = "arn:${v.std_map.iam_partition}:sns:${v.std_map.aws_region_name}:${v.std_map.aws_account_id}:${module.name_map[env].data[local.name_key].name_effective}"
    }
  }
  dead_letter_alarm_name_map = {
    for env, _ in var.std_map_map : env => module.dead_letter_queue[env].data[local.name_key_dead_letter].alarm[local.name_key_alarm].name_effective
  }
  env_map = {
    for env, v in var.std_map_map : env => {
      arn_map        = local.arn_map[env]
      name_effective = module.name_map[env].data[local.name_key].name_effective
      # Both queues take messages from the topic: the queue its events, the dead-letter
      # queue those SNS could not deliver. SQS moves messages between them without a grant.
      queue_policy_json_map = {
        for k in ["dead_letter_queue", "queue"] : k => jsonencode({
          Version = "2012-10-17"
          Statement = [{
            Action    = "sqs:SendMessage"
            Condition = { ArnEquals = { "aws:SourceArn" = local.arn_map[env].topic } }
            Effect    = "Allow"
            Principal = { Service = "sns.amazonaws.com" }
            Resource  = local.arn_map[env][k]
            Sid       = "SnsSendMessage"
          }]
        })
      }
      std_map = v.std_map
    }
  }
  name_key             = "announcement"
  name_key_alarm       = "message_visible"
  name_key_dead_letter = "announcement_dead_letter"
  output_data = {
    env_map = {
      for env, _ in local.env_map : env => {
        configuration_set = module.configuration_set[env].data[local.name_key]
        dead_letter_alert = module.dead_letter_alert[env].data[local.name_key_dead_letter]
        dead_letter_queue = module.dead_letter_queue[env].data[local.name_key_dead_letter]
        key               = module.key[env].data[local.name_key]
        queue             = module.queue[env].data[local.name_key]
        topic             = module.topic[env].data
      }
    }
    sender = merge(module.sender.data[var.sender_address], {
      sender_address = var.sender_address
    })
  }
}
