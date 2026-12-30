# Test fixture: a managed version with TerraformInitial and the AWSCURRENT label that
# Secrets Manager adds to a secret's first version. The fixture uses a value that
# differs from the module's test input. The resource addresses match the module's
# configuration so Terraform plans against this existing version.

resource "aws_secretsmanager_secret" "this_secret" {
  for_each = toset(["initialized"])
  name     = "existing-${each.key}"
}

resource "aws_secretsmanager_secret_version" "initial_value" {
  for_each       = aws_secretsmanager_secret.this_secret
  secret_id      = each.value.id
  secret_string  = "existing"
  version_stages = ["AWSCURRENT", "TerraformInitial"]
}
