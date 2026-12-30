data "aws_iam_policy_document" "cloudtrail_policy" {
  for_each = var.allow_cloudtrail ? { this = {} } : {}
  statement {
    actions = [
      "kms:DescribeKey",
      "kms:GenerateDataKey"
    ]
    principals {
      identifiers = ["cloudtrail.amazonaws.com"]
      type        = "Service"
    }
    resources = ["*"]
    sid       = "EnableCloudtrailPermissions"
  }
}

data "aws_iam_policy_document" "cognito_policy" {
  for_each = var.allow_cognito ? { this = {} } : {}
  statement {
    actions = [
      "kms:Encrypt",
      "kms:GenerateDataKey",
    ]
    condition {
      test     = "StringEquals"
      values   = [var.std_map.aws_account_id]
      variable = "aws:SourceAccount"
    }
    principals {
      identifiers = ["cognito-idp.amazonaws.com"]
      type        = "Service"
    }
    resources = ["*"]
    sid       = "EnableCognitoPermissions"
  }
}

data "aws_iam_policy_document" "iam_delegation_policy" {
  for_each = var.allow_iam_delegation ? { this = {} } : {}
  statement {
    actions = ["kms:*"]
    principals {
      identifiers = ["arn:${var.std_map.iam_partition}:iam::${var.std_map.aws_account_id}:root"]
      type        = "AWS"
    }
    resources = ["*"]
    sid       = "EnableIamUserPermissions"
  }
}

# SNS supplies the topic ARN in its encryption context. The topic policy scopes publishing
# to the SES configuration set.
data "aws_iam_policy_document" "ses_policy" {
  for_each = var.ses_sns_topic_arn == null ? {} : { this = var.ses_sns_topic_arn }
  statement {
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
    ]
    condition {
      test     = "StringEquals"
      variable = "kms:EncryptionContext:aws:sns:topicArn"
      values   = [each.value]
    }
    principals {
      identifiers = ["ses.amazonaws.com"]
      type        = "Service"
    }
    resources = ["*"]
    sid       = "EnableSesPermissions"
  }
}

data "aws_iam_policy_document" "final_policy" {
  source_policy_documents = concat(
    var.allow_cloudtrail ? [data.aws_iam_policy_document.cloudtrail_policy["this"].json] : [],
    var.allow_cognito ? [data.aws_iam_policy_document.cognito_policy["this"].json] : [],
    var.allow_iam_delegation ? [data.aws_iam_policy_document.iam_delegation_policy["this"].json] : [],
    [for policy in data.aws_iam_policy_document.ses_policy : policy.json],
  )
}

resource "aws_kms_key_policy" "this_policy" {
  for_each = var.policy_create ? { this = {} } : {}
  key_id   = var.key_id
  policy   = local.final_policy_json
}
