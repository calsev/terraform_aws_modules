# The real AWS provider renders the policies and makes no call: it skips every credential,
# region and account check, and nothing is applied.

provider "aws" {
  access_key                  = "test"
  region                      = "us-east-1"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
}

variables {
  allow_access_point = false
  bucket_name        = "test-bucket"
  sid_map            = {}
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "inf-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = { s3 = { bucket = {}, object = {} } }
    tags                           = { Owner = "test" }
  }
}

run "no_write_is_denied_by_default" {
  command = plan
  assert {
    condition     = jsonencode([for s in flatten([output.iam_policy_doc.Statement]) : s.Sid]) == jsonencode(["DenyInsecureAccess"])
    error_message = "A bucket that names no write-protected objects must keep its policy."
  }
}

run "only_the_exempt_roles_write_the_objects" {
  command = plan
  variables {
    deny_object_write_map = {
      Ledger = {
        exempt_role_name_list = ["one", "path/two"]
        object_key_list       = ["ledger/a/*", "ledger/b/*"]
      }
    }
  }
  # The whole statement: a second condition would narrow the deny, and another action
  # would block reads
  assert {
    condition = jsonencode([
      for s in output.iam_policy_doc.Statement : merge(s, { Action = sort(s.Action), Condition = { for k, v in s.Condition : k => { for k2, v2 in v : k2 => sort(v2) } }, Resource = sort(s.Resource) })
      if s.Sid == "DenyLedgerWrite"
      ]) == jsonencode([{
        Action = ["s3:DeleteObject", "s3:DeleteObjectVersion", "s3:PutObject"]
        Condition = {
          ArnNotEquals = { "aws:PrincipalArn" = ["arn:aws:iam::123456789012:role/one", "arn:aws:iam::123456789012:role/path/two"] }
        }
        Effect    = "Deny"
        Principal = "*"
        Resource  = ["arn:aws:s3:::test-bucket/ledger/a/*", "arn:aws:s3:::test-bucket/ledger/b/*"]
        Sid       = "DenyLedgerWrite"
    }])
    error_message = "Everyone but the exempt roles must be denied writing and deleting the objects, and nothing else."
  }
  assert {
    condition     = jsonencode([for s in output.iam_policy_doc.Statement : s.Sid]) == jsonencode(["DenyInsecureAccess", "DenyLedgerWrite"])
    error_message = "The bucket's other statements must stay."
  }
}

# With every other statement off, the module writes a placeholder policy instead of none
run "the_deny_alone_is_a_policy" {
  command = plan
  variables {
    allow_insecure_access = true
    deny_object_write_map = {
      Ledger = {
        exempt_role_name_list = ["one"]
        object_key_list       = ["ledger/*"]
      }
    }
  }
  assert {
    condition     = jsonencode([for s in flatten([output.iam_policy_doc.Statement]) : s.Sid]) == jsonencode(["DenyLedgerWrite"])
    error_message = "The deny must replace the empty policy, not join it."
  }
}
