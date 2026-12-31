locals {
  policy_map = module.mobile_analytics_policy.data.policy_map
  output_data = {
    iam_policy_arn_map_mobile_analytics = { for key, policy in local.policy_map : key => policy.iam_policy_arn }
    iam_policy_doc_map_mobile_analytics = { for key, policy in local.policy_map : key => policy.iam_policy_doc }
    iam_role_arn_mobile_analytics       = module.mobile_analytics_role.data.iam_role_arn
    iam_role_data_mobile_analytics      = module.mobile_analytics_role.data
  }
}
