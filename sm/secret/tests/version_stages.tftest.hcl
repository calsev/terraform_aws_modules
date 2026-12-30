# The managed initial version is labeled TerraformInitial and nothing else. Listing
# AWSCURRENT would make a recreated version (after Secrets Manager deleted the old,
# unlabeled one) replace the live value. See the comment in main.tf.

mock_provider "aws" {}

# The real initial value is sensitive, which terraform test refuses in the module's
# unmarked outputs (the test makes this module the root). A plain stand-in is enough here.
override_module {
  target = module.initial_value
  outputs = {
    data       = { initialized = {} }
    secret_map = { initialized = "initial" }
  }
}

# The IAM policies need the real std_map access actions, and are not under test.
override_module {
  target  = module.this_policy
  outputs = { data = {} }
}

variables {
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
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
  secret_map = {
    initialized = {
      secret_random_init_type = "password"
    }
    uninitialized = {}
  }
}

run "the_initial_version_is_labeled_terraform_initial_only" {
  command = plan

  assert {
    condition     = aws_secretsmanager_secret_version.initial_value["initialized"].version_stages == toset(["TerraformInitial"])
    error_message = "The initial version must be created with exactly the TerraformInitial label, never AWSCURRENT."
  }

  assert {
    condition     = keys(aws_secretsmanager_secret_version.initial_value) == ["initialized"]
    error_message = "Only a secret with an initial value gets a managed version."
  }
}

# The creation run plans from an empty state, where ignore_changes has no prior values
# to preserve. Apply the fixture to populate state, then check that planning the module
# keeps the recorded labels and value even though its configuration differs.
run "an_existing_version_is_applied" {
  state_key = "existing_version"

  module {
    source = "./tests/existing_version"
  }
}

run "an_existing_version_keeps_its_labels_and_value" {
  command   = plan
  state_key = "existing_version"

  assert {
    condition     = aws_secretsmanager_secret_version.initial_value["initialized"].version_stages == toset(["AWSCURRENT", "TerraformInitial"])
    error_message = "The labels of an existing version must stay as they are: version_stages must be in ignore_changes."
  }

  assert {
    condition     = nonsensitive(aws_secretsmanager_secret_version.initial_value["initialized"].secret_string) == "existing"
    error_message = "The value of an existing version must stay as it is: secret_string must be in ignore_changes."
  }
}
