resource "aws_secretsmanager_secret" "this_secret" {
  for_each                       = local.lx_map
  force_overwrite_replica_secret = each.value.force_overwrite
  kms_key_id                     = each.value.kms_key_id
  name                           = each.value.name_effective
  policy                         = each.value.resource_policy_json
  recovery_window_in_days        = each.value.recovery_window_days
  # replica # TODO
  tags = each.value.tags
}

module "initial_value" {
  source                                      = "../../secret/init_value"
  secret_map                                  = local.create_init_value_map
  secret_random_special_character_set_default = var.secret_random_special_character_set_default
}

# The version Terraform manages carries its own label, TerraformInitial, for good:
# - Rotation (or put-secret-value by hand) moves AWSCURRENT and AWSPREVIOUS off it, and
#   Secrets Manager deletes unlabeled versions once a secret has more than 100. The
#   provider then finds the version gone and creates it again, which without its own
#   label would move AWSCURRENT to the initial value. The label keeps it from deletion.
# - A version created with version_stages gets only those labels, so a recreation leaves
#   AWSCURRENT where it is. The first version of a new secret still gets AWSCURRENT too.
# Never list AWSCURRENT here: a recreation would then replace the live value.
# version_stages is ignored after creation, so the labels rotation moves stay as they are.
resource "aws_secretsmanager_secret_version" "initial_value" {
  for_each = local.create_init_value_map
  lifecycle {
    ignore_changes = [
      secret_string, # This is the initial value; rotate externally after
      version_stages,
    ]
  }
  secret_id      = aws_secretsmanager_secret.this_secret[each.key].id
  secret_string  = module.initial_value.secret_map[each.key]
  version_stages = ["TerraformInitial"]
}
