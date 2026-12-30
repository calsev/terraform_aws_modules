# The real provider renders IAM policy documents locally. The plan needs no AWS calls.
provider "aws" {
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
}

mock_provider "aws" {
  alias = "mock"
}

run "std_map" {
  command = plan

  module {
    source = "../../../../common"
  }

  providers = {
    aws = aws.mock
  }

  variables {
    std_var = {
      app             = "test"
      aws_account_id  = "123456789012"
      aws_region_name = "us-west-2"
      env             = "dev"
    }
  }
}

run "scoped_secret_policies" {
  command = plan

  variables {
    std_map = run.std_map.std_map
    policy_map = {
      secret = {
        sm_secret_name     = "example-secret"
        policy_access_list = ["read", "write", "read_write"]
      }
      parameter = {
        ssm_param_name = "example-parameter"
      }
    }
  }

  assert {
    condition = alltrue([
      for access in ["read", "write", "read_write"] :
      toset(flatten([
        for statement in output.data["secret"].policy_map[access].iam_policy_doc.Statement : statement.Resource
      ])) == toset(["arn:aws:secretsmanager:us-west-2:123456789012:secret:example-secret*"])
    ])
    error_message = "Every Secrets Manager policy variant must be scoped to the named secret's ARN."
  }

  assert {
    condition = alltrue([
      for access in ["read", "write", "read_write"] :
      length(setintersection(flatten([
        for statement in output.data["secret"].policy_map[access].iam_policy_doc.Statement : statement.Action
      ]), ["secretsmanager:ListSecrets", "secretsmanager:GetRandomPassword"])) == 0
    ])
    error_message = "Scoped Secrets Manager policies must grant neither ListSecrets nor GetRandomPassword."
  }

  assert {
    condition = length(setsubtract(["secretsmanager:DescribeSecret", "secretsmanager:GetSecretValue", "secretsmanager:ListSecretVersionIds"], flatten([
      for statement in output.data["secret"].policy_map["read"].iam_policy_doc.Statement :
      statement.Action if statement.Effect == "Allow"
    ]))) == 0
    error_message = "The Secrets Manager read policy must retain the scoped read actions."
  }

  assert {
    condition = alltrue([
      for access in ["read", "read_write"] :
      toset(flatten([
        for statement in output.data["parameter"].policy_map[access].iam_policy_doc.Statement : statement.Resource
      ])) == toset(["arn:aws:ssm:us-west-2:123456789012:parameter/example-parameter"])
    ])
    error_message = "SSM read and read-write policies must be scoped to the named parameter's ARN."
  }

  assert {
    condition = alltrue([
      for access in ["read", "read_write"] :
      !contains(flatten([
        for statement in output.data["parameter"].policy_map[access].iam_policy_doc.Statement : statement.Action
      ]), "ssm:DescribeParameters")
    ])
    error_message = "SSM read and read-write policies must omit DescribeParameters."
  }

  assert {
    condition = length(setsubtract(["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"], flatten([
      for statement in output.data["parameter"].policy_map["read"].iam_policy_doc.Statement :
      statement.Action if statement.Effect == "Allow"
    ]))) == 0
    error_message = "The SSM read policy must retain the scoped read actions."
  }
}
