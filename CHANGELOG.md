# Changelog

## 0.176.0

### General

* `budget/budget` now uses `historical_budget_adjustment_period` for
  `HISTORICAL` auto-adjustment. Historical budgets require a period.
* **Breaking:** `budget/budget` now types `historical_budget_adjustment_period`
  as a number in `budget_map` and `budget_auto_adjustment_map_default`. Terraform
  still accepts numeric strings such as `"3"` and rejects nonnumeric values for
  both `HISTORICAL` and `FORECAST` entries. The period in `auto_adjustment_map`
  in the module's `data` output changes from a string to a number.
* **Breaking:** `budget/budget` removes the provider-computed
  `last_auto_adjust_time` and `historical_lookback_available_period_list` fields
  from its inputs and from `auto_adjustment_map` in the `data` output. Existing
  input objects that contain those fields still plan, and Terraform discards the
  extra fields.
* **Breaking:** Removed the unusable `iam/policy/name_map` module.

## 0.175.0

### General

* **Breaking:** Image build and static web pipelines no longer wait at a manual
  approval (stage `Terraform`, action `Apply`) in environments starting with `st`
  or `pr`, and the `ci_cd/apply_gate` module that defined it is removed. This
  covers `ci_cd/build_image`, `app/ecs_app` with an image build, and
  `app/web_static`. The next apply removes the stage from existing pipelines.
  Releases started by a configured push trigger then proceed without that wait.

  **If you rely on the approval**

  In the same upgrade, append your own manual approval as the last stage of the
  app's or site's existing `build_stage_list`. It then runs where the old one
  did, just before `ImageBuild` or `Deploy`. Set `input_artifact_list = []`,
  because actions take `SourceArtifact` by default and an approval takes none.

  ```terraform
  build_stage_list = [
    # Your existing stages
    {
      action_map = {
        Apply = {
          category            = "Approval"
          configuration       = { CustomData = "Approve once Terraform is applied" }
          input_artifact_list = []
          owner               = "AWS"
          provider            = "Manual"
          version             = "1"
        }
      }
      name = "Terraform"
    },
  ]
  ```

  **Releases in progress during the apply**

  When a pipeline's definition changes, CodePipeline cancels active `SUPERSEDED`
  and `QUEUED` executions after their in-progress actions finish. `PARALLEL`
  executions can continue on the old definition and may still wait at the old
  approval. To run a waiting release through the updated pipeline, start a new
  execution after the apply.

## 0.174.0

### General

* **Breaking:** `cdn/distribution` and `app/web_static` use CloudFront standard
  logging v2 for distributions with a logging bucket. Delivery is managed in
  `us-east-1` and still uses the configured S3 bucket. The cookie setting carries
  over. Distributions without a logging bucket keep logging disabled.

  **Before upgrading**

  - Verify that the bucket belongs to the distribution's account and that its
    name has no dots. Hold the upgrade until you have a supported bucket.
  - Update the Terraform-managed bucket policy before switching. Allow
    `delivery.logs.amazonaws.com` to call `s3:GetBucketAcl` on the bucket and
    `s3:PutObject` under the effective object path, with the
    `s3:x-amz-acl = bucket-owner-full-control` condition on writes. Scope both
    grants to the distribution's account (`aws:SourceAccount`) and to
    `arn:aws:logs:us-east-1:<account-id>:*` (`aws:SourceArn`). The bucket
    module's `allow_log_waf` supplies these grants for any prefix when its stack
    runs in `us-east-1`. For a bucket stack in another region, supply the
    `us-east-1` grants in its managed policy. If AWS appends a missing statement,
    incorporate that grant into the Terraform policy and review the bucket stack
    plan before the next apply so Terraform retains the grant. With SSE-KMS, use
    a customer managed KMS key and grant the delivery service use of it in the
    key policy.
  - Give the deployer the CloudWatch Logs permissions in `us-east-1` to put,
    get, describe and delete delivery sources and destinations, and to create,
    get, describe, update and delete deliveries. Include `logs:TagResource`,
    `logs:UntagResource` and `logs:ListTagsForResource` for delivery resource
    tags. The deployer also needs `cloudfront:AllowVendedLogDeliveryForResource`
    and, where AWS must add statements, `s3:GetBucketPolicy` and `s3:PutBucketPolicy`.
  - Use `aws logs describe-delivery-sources --region us-east-1` to find a
    source for the distribution ARN and `aws logs describe-deliveries --region us-east-1`
    to list its attached deliveries. To adopt a matching setup, import the source
    and destination by name and the delivery by ID into
    `aws_cloudwatch_log_delivery_source.this_log_source`,
    `aws_cloudwatch_log_delivery_destination.this_log_destination`, and
    `aws_cloudwatch_log_delivery.this_log_delivery` at the distribution's
    module and instance address. For `app/web_static`, use its nested
    `module.cdn` and the site key. When the AWS provider defaults to another
    region, append `@us-east-1` to the source name, destination name, and
    delivery ID passed to `terraform import`. Verify the plan keeps all three
    resources and leaves other deliveries alone. Terraform plans to replace a
    source named differently from the distribution ID. Detach its deliveries
    before replacing it, since AWS refuses to delete an attached source. Hold the
    switch if this would interrupt another delivery until its owner has a
    migration plan.

  **When switching**

  - The direct switch can lose log lines. Keep the legacy bucket ACL grant
    until v2 records arrive and legacy files stop.
  - A custom prefix, with or without a trailing slash, keeps its legacy S3
    folder. An empty prefix moves logs from the bucket root to
    `AWSLogs/<account-id>/CloudFront/`.
  - The new files use tab-delimited W3C with the 33 legacy columns in this order:
    `date`, `time`, `x-edge-location`, `sc-bytes`, `c-ip`, `cs-method`,
    `cs(Host)`, `cs-uri-stem`, `sc-status`, `cs(Referer)`, `cs(User-Agent)`,
    `cs-uri-query`, `cs(Cookie)`, `x-edge-result-type`, `x-edge-request-id`,
    `x-host-header`, `cs-protocol`, `cs-bytes`, `time-taken`, `x-forwarded-for`,
    `ssl-protocol`, `ssl-cipher`, `x-edge-response-result-type`,
    `cs-protocol-version`, `fle-status`, `fle-encrypted-fields`, `c-port`,
    `time-to-first-byte`, `x-edge-detailed-result-type`, `sc-content-type`,
    `sc-content-len`, `sc-range-start`, `sc-range-end`. The file header can
    differ. Check any reader that depends on the legacy header.

## 0.173.1

### Bugfix

* The ECS app module plans when the app's ECR repository exists but holds no image. The provider reads such a repository's images as null, which the image tag check could not iterate. The service gets no tasks until the pipeline publishes its tag.

## 0.173.0

### General

* The minimum AWS provider version is 6.57.1. Secrets Manager secret outputs and VPC peering by VPC ID use attributes that older versions do not provide. If your lock file selects an older version, update your AWS provider constraint and run `terraform init -upgrade`.

## 0.172.1

### General

* Update TFLint to 0.66.0, the AWS ruleset to 0.50.0, and the Terraform ruleset to 0.17.0.

### Bugfix

* Check the installed TFLint version even when its update notice names the pinned release. Use the TFLint configuration to select the same ruleset versions for CI installation and the dependency mirror.
* Run standalone Terraform lint with the pinned TFLint on PATH and initialize its rulesets from the library configuration.

## 0.172.0

### General

* The ECS app and image build modules can build and publish an app's image without build specs in the repo. Set `image_docker_context_path`, or its default, to the directory that holds the Dockerfile.
* The ECS app module starts no task until the image tag its service runs exists in ECR. The deploy stage then sets the configured count, so a new app needs one apply and one pipeline run. Terraform lists the tags of the app's repository on each plan, which needs `ecr:ListImages`. If the tag of a running service is gone, the next apply scales the service to zero. `DAEMON` services have no count and are unaffected. Apply the updated pipeline before the next release, as its deploy stage needs the new settings and permission.
* The rolling deploy stage of the ECS app module runs from the applied pipeline alone. The generated deploy script and spec go, and `path_repo_root_to_spec_directory` and `path_terraform_app_to_repo_root` are needed only for CodeDeploy apps. On upgrade, apply before you remove the generated files from the repo, as the earlier pipeline still reads them.
* The deploy actions of the ECS app module take the pipeline's `SourceArtifact` unless `build_artifact_name` or its default names another artifact.
* The user pool module can choose the version of the sign-in pages on its domain with `managed_login_version`. Version 2, managed login, gives every client of the pool Cognito's default style. Pools that leave it unset are unchanged.

### Bugfix

* The ECS app module waits for the load balancer listener rules to attach target groups before creating the services that use them.

## 0.171.2

### Bugfix

* The Lambda function module waits for its S3 archive upload before creating or updating the function.

## 0.171.1

### Bugfix

* The Lambda function module accepts string S3 object version IDs for both per-function packages and the module default.

## 0.171.0

### General

* The ECR repository mirror accepts `execute_command_log_encryption_enabled` to control whether ECS Exec requires customer-managed encryption for its CloudWatch logs. Leave it unset to use the ECS compute default.

### Bugfix

* The RDS instance module creates alarms only for instances it creates. Entries with `create_instance = false` return an empty `alarm` map and still expose the computed configuration in `alarm_map`. On upgrade, review the planned removal of existing alarms and set up replacement monitoring for any alarms you still need before applying.

## 0.170.0

### General

* Publish an annotated version tag after each release merges into main.
* Add tooling for shared Terraform provider locks, stack dependency ordering, and interrupt handling for Terraform commands.
* S3 buckets can grant CloudFront legacy standard log delivery with `allow_log_cloudfront_legacy`. Enable bucket ACLs with `enforce_object_ownership = false` before using this setting.

### Bugfix

* Cognito identity pool roles accept data containing just the identity pool ID.
* Fix the IAM policy ARN and document outputs for mobile analytics and the policy output for Step Functions.
* Fail before writing rendered Terraform when a tracked generated file has lost its template.
* Skip GitHub workflow directories when generating Terraform lint targets.
* Honor no-format markers in nested JSON and use the development isort settings in lint.
* Correct underscore-to-hyphen bucket names in S3 imports and exclude deposed objects from Terraform plan totals.

## 0.169.0

### New modules

* Announcement email app (SES sending events through an encrypted SNS topic to SQS)
* Batch blue/green compute
* Batch counter (consumable resource)
* Batch job queue
* CI/CD Terraform apply gate
* EventBridge Scheduler schedule and schedule group

### General

* All modules require AWS provider 6.20 and Terraform 1.4 (RDS instance and announcement email 1.9); Batch job and counter also use awscc
* ECS task, Batch job and CodeDeploy group failure alerts move to shared monitoring-stack rules (monitor_data.failure_alert); per-resource alert inputs are removed and outputs check the shared rules exist
* ECS app runs one-off tasks before and after the service deploy (pre_deploy_task_map, post_deploy_task_map), optionally after old tasks drain (wait_for_old_tasks)
* ECS app CodeDeploy deploys register a task definition pinned to the published image digest and tag the released image deployed-*; deploy_producer lets a deploy-only pipeline follow another's release
* ECS app takes per-target rule_condition_map; an HTTPS rule with explicit hosts and no certificate reuses the listener's certificate
* Image build and static web pipelines wait at a Terraform apply gate in environments starting with st or pr
* Image build can export the published digest (export_deploy_digest); builds in environments starting with st pin per-arch digests and add an ImageComplete stage
* CI/CD pipe takes execution_mode, per-action run_order and push file path filters; approval actions get no namespace
* CI/CD account basic build role can use a source connection (build_basic_code_star_connection)
* ECR repo protect_deployed_images keeps deployed-* images; default lifecycle tag rules drop the per-environment tags; scan on push is left to registry scan rules
* ECS clusters enable Container Insights only in environments starting with pr (container_insights_disabled_cluster_keys opts out); account default mode is disabled
* ECS EC2 instances skip detailed monitoring, and the CloudWatch agent in environments starting with dev or st; instance template takes cloudwatch_agent_metrics_enabled
* CloudWatch ECS agent config drops the unused io_time and tcp_established metrics
* Batch compute can skip its own job queue (job_queue_enabled) and takes per-item detailed monitoring and CloudWatch agent settings
* Batch job takes counters (consumable_resource_map, counter_total), retry attempts and a log group; outputs job_definition_arn_latest
* Cognito user pool Lambda triggers are set by lambda_trigger_map, replacing the lambda_arn_* inputs; pre-token-generation event version
* Cognito user pool takes email MFA, SMS MFA message and configuration, password history, tier and advanced security mode, replacing advanced_security_mode_enabled
* OpenVPN instance backs up its server hourly to S3 under its own KMS key and restores at boot (backup_migrate_script)
* OpenVPN behind a network load balancer forwards only UDP 1194, admitting the load balancer only; admin web and API listener inputs removed
* RDS instance alarm thresholds come from the instance class (db_instance_class_map) and allocated storage; adds connections, replication slot lag and transaction ID age alarms, drops IOPS alarms
* RDS instance class defaults to db.t4g.small
* DocumentDB cluster alarms for CPU, freeable memory and volume IOPS
* Alarm maps pass datapoints to trigger and missing-data treatment
* DynamoDB on-demand tables get only their own alarms
* ELB listeners take HSTS, content type and frame options response headers; load balancer attaches more certificates (attached_certificate_key_list)
* Listener rule conditions take path_regex_list, and rules are checked against the AWS limit of 5 condition values
* WAF ACL rules can match an earlier count rule's label or a URI path regex, and exclude hand-edited exemption IP sets; headers and query arguments can be redacted from logs
* VPC endpoints: no standard interface endpoints by default; endpoint_map_additional adds endpoints to one VPC
* SNS topic can allow CloudWatch alarms and an SES configuration set to publish; subscriptions take a dead-letter queue
* SES configuration set event destinations can be SNS topics
* KMS key takes allow_cognito per key and an SNS topic SES may use it for
* S3 bucket deny_object_write_map lets only named roles write or delete given objects
* CDN domains can answer CORS preflight (response_cors_preflight_enabled)
* SQS dead-letter queue takes max message size and retention hours
* SM secret's Terraform version carries its own TerraformInitial label, so a recreation never moves AWSCURRENT
* Secret and SSM access no longer grants account-wide reads; secret rotation grants GetRandomPassword itself
* Log group policies cover the log group ARN as well as its streams
* IAM role outputs iam_role_arn once its policies are attached; Batch IAM creates the Spot and Spot Fleet service-linked roles
* Resource policy statements for access resources and SNS topics take an explicit action_list
* Common: a workspace named for an environment takes no name suffix; other workspaces are copies named apart (workspace input)
* AWS account alerts turn off CloudTrail Insights, and alert topics allow CloudWatch alarms
* Timestream InfluxDB uses one parameter group default everywhere and outputs a read policy for its auth secret
* ElastiCache user updates wait up to 15 minutes
* Terraform tests for ECS app and task, image build, pipe, deploy group, Batch, Cognito, ELB, WAF, RDS, S3, SNS, secrets and others
* Bump pex and packaging for Lambda layer builds
* Bump deps for ECR mirror

### Bugfix

* Batch compute honors instance_allocation_strategy
* CDN response header policy headers and custom header overrides
* CI/CD build S3 cache location
* CodePipeline can drop a push file path filter
* Cognito invite email message template default
* ELB listener rule query string conditions
* KMS key Cognito statement no longer follows allow_cloudtrail
* Lambda function ephemeral storage defaults to 512 MiB, which CreateFunction requires
* Instance template quotes user data commands, so ": " and " #" no longer break cloud-init
* ECS dashboard reads EC2 metrics at their 5-minute period
* ECR mirror trigger passes the task role, and the ECS start-task policy allows tagging at RunTask
* S3 bucket lifecycle expires delete markers without expiration days
* Lambda apps set their own log level under the Lambda runtime
* Backup plan copy action plans when its destination vault is created in the same apply

## 0.168.0

### New modules

* Directory Service user
* ElastiCache user group
* Lambda layer and layer permission
* Lambda layer cleaner app
* SES receipt rule and receipt rule set

### General

* ElastiCache user group and Lambda layer permission require AWS provider 6 for per-resource regions
* ECS app can be deployed by another app's pipeline, sharing its image (pipe_deploy_with_app_key)
* Batch job takes an attempt timeout
* CDN domains can share an origin bucket; public key comments and key group membership are left to key rotation
* Directory takes a description and can enable the directory data API (MicrosoftAD); WorkSpaces directory and workspace follow
* DocumentDB cluster engine version is managed, not ignored
* ElastiCache cluster takes an RBAC user group; fix subnet_group_key and transit_encryption_required types
* S3 bucket CORS configuration is set by cors_enabled (default website_enabled); bucket identity policy skips empty statements
* Secret rotation plans with a rotation function created in the same apply, and waits for its permission
* Additional SG maps take CIDRs
* WAF ACL rate rules can exclude IPv4 CIDRs
* Bump deps for ECR mirror

## 0.167.0

### New modules

* DocumentDB cluster, instance and cluster parameter group

### General

* module-gen make target scaffolds a module's variables from a resource-only main.tf.in
* Document why image builds default to both arches
* Bump deps for ECR mirror

## 0.166.0

### General

* ECR policy now takes list of repo names
* Secret data takes secret_id (name or ARN) and secret_is_param, replacing sm_secret_name, ssm_param_name and std_map
* Secret random reads each secret once it is ready, so a changing secret no longer defers every read
* SM secret and SSM parameter secret output ready_arn_map
* CI/CD account requires exactly one of ssm_param_name and sm_secret_name per credential
* SES domain receive_enabled points the domain MX at SES receiving
* ECS task failure alert also fires when a task fails to start
* ECR repo lifecycle keeps environment and version tags in their own rules
* Batch compute and instance template use AL2023 for GPU
* Bump deps for ECR mirror

### Bugfix

* SES DKIM records for subdomain identities
* ECS task failure alert links to the cluster, not the capacity provider
* S3 bucket policy drops statements with no actions
* DNS zone MX records overwrite existing records
* GuardDuty RDS_DATA_RISK add-on drift
* KMS key rotation period of 0 uses the AWS default
* Untagged Lambda listing with an empty AWS_PROFILE

### Security

* OpenVPN web and API ports no longer open publicly

## 0.165.0

### General

* ECS service AZ rebalance param
* IAM policy access_list controls policy creation only - docs are always created
* IAM policy usage reduction
* Secret rotation defaults to inline read_write permissions

## 0.164.0

### General

* Extra SG for VPC stack

## 0.163.0

### General

* Bump deps for ECR mirror
* Accelerator support for CDN origin
* Variables for CI/Cd pipe stack

### Bugfix

* Key error when deleting security group

## 0.162.0

### General

* Scope down URI for WAF ACL
* Update Terraform and tflint versions

### Bugfix

* Deprecation warnings for ipv6_cidr_block

## 0.161.0

### New modules

* Cognito resource server

### General

* Environment variable map for image build, ecs app
* Cert default zone detection

### Bugfix

* ECR repo mirror dependencies bumped
* S3 bucket support for no website
* S3 bucket lifecycle version expiration ignored if greater than lifecycle expiration

## 0.160.1

### Bugfix

* ECS app missing item parameters for listen ports
* S3 bucket output support for website disabled

## 0.160.0

### New modules

* RDS parameter group

## 0.159.0

### General

* CDN bucket notification supported
* CDN cache policy override
* CI/CD bucket notifications enabled by default
* Lambda auto monitor can run as Lambda
* EFS module updated, elastic throughput by default
* Secret Manager import improved

### Bugfix

* Sagemaker domain user group ignored by lifecycle to prevent dirty plans (bug in AWS API)

## 0.158.0

### General

* VPC Flow log additional fields

## 0.157.0

### General

* Cloudfront remove X-Frame-Options supported
* Codebuild variable env mapping

## 0.156.0

### General

* TLS policies updated

## 0.155.0

### General

* CORS preflight additional headers
* S3 object lock support

## 0.154.0

### General

* IAM assume role policy and base role support user list
* IAM user group module creates and attaches roles

## 0.153.0

### New modules

* Timestream InfluxDB instance

### General

* ECR repo mirror default schedule daily from weekly
* SG rule set default Influx rule
* VPC Gateway endpoints by default

## 0.152.0

### General

* Image build injects arch tag into manifest project
* ECR repo lifecycle max count default parameters added
* ECS compute params for exec log

## 0.151.0

### General

* Codepipeline support for non-triggered pipe
* ECR repo mirror app updated

## 0.150.0

### General

* Std and VPC map templates improved

### Bugfix

* ECR mirror target removal revert
* IAM role policy dependency added

## 0.149.1

### General

* Template for versions

## 0.149.0

### General

* Templating for ECS variables

## 0.148.0

### General

* Templating for ECS default variables

## 0.147.0

### General

* ECR repo mirror Python version update
* ECS account settings update

## 0.146.0

### General

* Code pipe webhook policy not created

### Bugfix

* S3 bucket website_endpoint deprecation
* Step function name scope

## 0.145.0

### General

* Cognito user pool custom email and sms sender support
* IAM resource policy for KMS supports Cognito

## 0.144.0

### General

* Improved web auth for Cognito user pool
* Valkey support for Elasticache

## 0.143.0

### New modules

* SES account

### General

* Cognito user pool support for domain identity
* SES engagement tracking off by default
* SES support for root domain

## 0.142.0

### General

* web_authn_configuration for Cognito user pool

### Bugfix

* Normalize EOL for multi-line strings

## 0.141.0

### General

* CORS support for wildcard domains
* AWS_REGION defined in all compute environments to support AWS JS SDK
* CDN support for source bucket notifications

### Bugfix

* Missing index permissions for Dynamo policy

## 0.140.0

### General

* Cloudfront error responses
* Latest AWS provider updates (Dynamo, S3)
* Latest tflint fixes

## 0.139.0

### New modules

* Cognito pool log

### General

* Codebuild default image aliases updated
* Cognito pool logging
* Cloudwatch log group default policy for write only
* Lambda VPC permissions updated

## 0.138.1

### Bugfix

* Compatibility and validation for new Lambda attributes

## 0.138.0

### General

* Lambda image-based functions

### Bugfix

* Dirty diff due to empty blocks in Glue job

## 0.137.1

### Bugfix

* Glue name reference connection by name instead of ID

## 0.137.0

### New modules

* Glue job

## 0.136.0

### New modules

* Glue connection

## 0.135.0

### New modules

* IAM role for glue job

### General

* Athena named query line ending normalization
* Security group support for new parameters
* Security group default TCP self in

## 0.134.0

### General

* New permission levels pull/push
* Expressiveness of ECR repo policy parameters
* SQS permissions adapted to pull/push
* SQS permissions removed PurgeQueue

### Bugfix

* Capitalization for some policy condition variables

## 0.133.0

### General

* Secret policy takes optional list of names

## 0.132.0

### General

* Backup S3 permissions
* Cognito client variable validation

## 0.131.0

### General

* VPC flow queries
* DNS64 disabled by default
* Athena cleanup for ELB, Config

## 0.130.0

### General

* Deduplicate CWAgent, EC2, EBS metrics
* Update EC2 dashboard metrics

## 0.129.0

### General

*  Reduce Cloudwatch metric cardinality for instances

## 0.128.0

### General

*  Config cost query

## 0.127.0

### General

*  SES configuration destinations

## 0.126.0

### General

*  CDN support for CORS '*' allowed origin

## 0.125.0

### Bugfix

* Path collisions for embedded Lambda archives

## 0.124.0

### New modules

* CORS preflight app

## 0.123.0

### General

* Default event trail Cloudwatch log flag

## 0.122.0

### General

* Cognito client app refresh token rotation

## 0.121.0

### General

* Exclude escaped characters from default secret rotation

### Bugfix

* Batch job support for Fargate cluster

## 0.120.0

### General

* Fargate support for Batch cluster

## 0.119.0

### General

* Improve matcher API for log group retainer

## 0.118.0

### General

* Parameterize log retention for ECS app

## 0.117.0

### General

* Parameterize log retention for alert account

## 0.116.1

### Bugfix

* Weekly snapshot for long-term Backup

## 0.116.0

### General

* Embed ECR login in CodeBuild role

## 0.115.0

### General

* Log retainer different retention for metric logs

## 0.114.1

### Bugfix

* EC2 reserved instance purchaser trigger permission

## 0.114.0

### New modules

* Kinesis stream

## 0.113.0

### New modules

* IAM polocy for Bedrock Knowledge Base

### General

* Add knowledge base policy to Bedrock IAM app

## 0.112.0

### General

* Update scripts makefile.py and tf_move.py

## 0.111.1

### Bugfix

* DNS zone support no MX records
* Security group rule set support public only

## 0.111.0

### New modules

* Vanta vulnerability accepter

### General

* Add monitoring for Batch ASG
* Remove Github webhook in Codepipeline
* ECR default to continuous scan

## 0.110.0

### General

* EC2 ASG protected scale in handled automatically in most cases
* ECS app Linux capabilties and devices
* ECS app target type and network mode to support host networking
* ECS managed draining explicitly enabled (was default true)
* OpenVPN instance backup bucket permission
* ECR repo lifecycle shortened to 7 days for consistency with vulnerability SLAs
* ELB anomaly mitigation handled automatically

## 0.109.0

### General

* Flatten IAM access-based policy to address Terraform module depth limit

## 0.108.0

### General

* ECS app support for instance refresh
* ECS app max instance age parameter
* ECS app scaling size parameter

## 0.107.1

### Security

* Bump dependencies for ECR repo mirror

## 0.107.0

### General

* EFS mount role added to IAM EC2 app

## 0.106.0

### New modules

* GuardDuty AWS account
* GuardDuty notification

### General

* Add sso to default Organization principles
* SNS topic identity policy moved to subdirectory of sns
* Embedded policy for SNS topic

### Bugfix

* Alarm for queue no longer created if queue not created

## 0.105.0

### New modules

* Lambda monitor
* Lambda auto monitor

### General

* Lambda monitoring embedded in function

## 0.104.0

### General

* DynamoDB support for multiple GSI

## 0.103.0

### New modules

* IAM app for Textract
* IAM policy for Textract

### General

* Monitoring for DynamoDB

## 0.102.0

### General

* Trigger for log retention on group creation
* Queue message age alarm

### Bugfix

* Trigger permission for log retention

## 0.101.0

### New modules

* Log group retention app

### General

* CPU monitoring for auto scaling group

## 0.100.0

### New modules

* Alarm map

### General

* ELB monitoring

## 0.99.0

### General

* RDS monitoring

## 0.98.0

### General

* AWS provider 6 support
* ECS per-port ELB mapping
* ECS custom instance profile

## 0.97.0

### General

* Several additional default VPC endpoints
* Generate modules

## 0.96.0

### New modules

* EC2 reserved instance purchaser

### General

* IAM identity policies now take an item map

## 0.95.1

### General

* ELB listener support for alias without cert

## 0.95.0

### General

* CodePipeline trigger updated for new provider
* Lambda ALB target now takes a lambda_data_map

## 0.94.0

### General

* Guard Duty Detector module now uses aws_guardduty_detector_feature instead of obsolete datasources
* S3 website docuemnts parameterized
* S3 default encryption algorithm now synthesized per encryption method

### Bugfix

* S3 default lifecycle rules now actually expire non-current objects

## 0.93.0

### General

* ECS app pipeline deploy is now synchronous
* ECS app protocols and health check are now parameterized
* ECR repo policy name now has a default append
* ECS task host volume support added
* ELB listener host pattern now distinguishes default and empty set
* ELB target now uses proxy protocol v1 by default
* IAM identity-based policy now supports name suffix
* S3 bucket now supports all name parameters
* S3 import script now supports bucket name override
* Bolt added to standard SG set

### Bugfix

* Sagemaker domain diff now cleaner. Due to provider issues, it remains impossible for the diff to be empty.

## 0.92.0

### General

* Add S3 Lambda notifications
* Enable Lambda notifications for CDN origin

## 0.91.0

### New modules

* IAM identity policy for assume role
* Organization organization
* Organization account

### General

* Add assume_role_account_map to base role

## 0.90.0

### New modules

* Secrets Manager secret rotation

### General

* Disable Github webhooks by default
* Default arch for Lambda is now arm64

### Bugfix

* Content support for Lambda function

## 0.89.0

### General

* Embed role for Batch job

## 0.88.0

### General

* Add DMARC config string to SES domain identity

### Bugfix

* Install missing Cloudwatch Agent on AL2023

## 0.87.0

### New modules

* Sagemaker domain

## 0.86.1

### General

* Cross-region IAM for Bedrock models

## 0.86.0

### General

* Support IAM for Bedrock inference profile

## 0.85.0

### General

* Prefix now optional for S3 trigger

## 0.84.0

### New modules

* SES IP pool

### General

* Improve support for IP pools for SES configurations

## 0.83.0

### New modules

* ECR AWS account

## 0.82.0

### General

* Remove deprecated inline_policies from aws_iam_role, use aws_iam_role_policies_exclusive

## 0.81.1

### General

* Add domain outputs to CDN distribution
* Add domain outputs to Cognito user pool

## 0.81.0

### New modules

* Resource policy for event bus

### General

* Manage resource policy for default event bus
* Embed resource policy in event bus

## 0.80.0

### New modules

* VPC endpoint

## 0.79.0

### General

* EFS support for ECS app
* Improve parameterization of ECS task
* Support content for Lambda function

### Bugfix

* IAM permission SQS ListQueues applied to '*' rather than queue

## 0.78.0

### General

* Parameterize build environment for ECS app, static web app, image build

## 0.77.0

### New modules

* Cognito identity pool
* Cognito user group
* IAM app for Bedrock
* IAM policy for DynamoDB
* IAM role for Cognito identity pool

### General

* Embed policy for DynamoDB table

## 0.76.1

### General

* Read-only EFS mount for Batch jobs
* CI/CD Pipeline webhook toggle

## 0.76.0

### General

* EFS support for Batch jobs

### Bugfix

* Fix connection to IPv4-only AWS services from duplex networks

## 0.75.0

### General

* Pipeline build list in image build outputs
* New ECS account settings to IAM app for ECS
* ECS exec support for task and app

## 0.74.0

### General

* DNS logging for Service Discovery zones

## 0.73.0

### New modules

* DNS AWS account

### General

* DNS for CDN distribution SANs
* Logging for DNS zones

## 0.72.0

### New modules

* IAM policy for Bedrock agent and alias

## 0.71.0

### New modules

* Macie AWS account

### General

* CDN logging support for static web app
* SANs for static web app and CDN
* Improved content security policy for static web app and CDN
* Tighter default CORS origin for S3 bucket
* Always set S3 bucket ownership control

## 0.70.0

### New modules

* Athena workgroup
* Lambda ALB target
* WAF logging configuration

### General

* Extend lambda permission naming
* WAF ACL support for logging

## 0.69.0

### General

* Refit default host memory for ECS task

## 0.68.0

### General

* Default host pattern for ALB listeners
* Lambda support for ALB target
* RDS secret per-instance name append

### Bugfix

* Units for default ELB stickiness duration

## 0.67.0

### New modules

* Backup plan
* Backup selection

## 0.66.0

### New modules

* Backup vault
* IAM app for Backup

## 0.65.0

### New modules

* GuardDuty detector
* Inspector enabler

## 0.64.0

### General

* Separate security groups for ECS app service and instance

## 0.63.0

### New modules

* App alert AWS account (was SNS alert AWS account)
* Cloudwatch log metric filter
* Cloudwatch metric alarm

### General

* Policy map parameterize default policies
* S3 support for WAF logging
* Subnets do not map public IPs by default

## 0.62.0

### New modules

* Config recorder
* S3 public access block

### General

* Config AWS account creates recorder
* Combine policies for assume role

## 0.61.0

### New modules

* KMS key identity policy
* KMS key resource policy
* KMS Key

### General

* Support KMS encryption for Cloudtrail trail

## 0.60.1

### General

* Add several examples

## 0.60.0

### New modules

* Account alternate contact
* Budgets budget
* Cloudtrail trail
* EC2 flow log
* IAM app for AWS support
* IAM service-linked role

### General

* Config service-linked role created by default
* S3 resource policy for Config recording
* Default requirements for passwords hardened
* Update S3 access point
* VPC NACL deny external SSH and RDP by default
* VPC flow log by default

## 0.59.0

### General

* WAF for ELB
* S3 buckets versioned by default
* Update WAF

## 0.58.0

### New modules

* ECS task execution role

### General

* ECR mirror pushes all architectures
* Default name append for RDS password secret
* Security group app is now a drop-in replacement for vpc_data_map

## 0.57.0

### General

* EC2 volumes encrypted by default
* EBS default encryption added to ECS account
* ELB deletion protection and drop invalid headers by default
* Secure transport policy for S3 buckets
* Log export for RDS by default

## 0.56.0

### New modules

* Access Analyzer analyzer

### General

* Directory internal by default
* Add default security group for Active Directory

### Bugfix

* Fix target protocol for OpenVPN TCP listener

## 0.55.0

### New modules

* Instance connect endpoint

### General

* Add ELB support to OpenVPN
* Add EC2 connect to VPC networking
* Add suspended processes to ALB
* Add SSM Managed instance permissions to base instance profile

## 0.54.0

### General

* Support NLB target and listener

## 0.53.0

### New modules

* Workspaces workspace

### General

* Add default rules for RDP

## 0.52.0

### New modules

* Workspaces default role
* Workspaces directory

### General

* Support all networking modes for ELB

## 0.51.0

### New modules

* Directory Service Directory

### General

* Creation flags for costly resources
* Default lifecycle rule for intelligent tiering
* Standardize keys for VPC resources

## 0.50.0

### New modules

* IAM policy for ECS service

### General

* Support multi-port ECS apps

## 0.49.0

### General

* Refactor certificate and rules for ECS app into ELB target map

### Bugfix

* Fix target key for ECS app with custom ELB target and blue-green deployment

## 0.48.0

### New modules

* Access resource policy for S3 bucket

### General

* Refactor ELB target map for ECS service
* ELB listener forward rule default to weight of 1
* Remove conditions for log resource policies for event account
* Improve name handling for base identity policy
* Add embedded policy for S3 bucket

## 0.47.1

### General

* Namespace ELB log databases

## 0.47.0

### New modules

* Athena database
* Athena named query

### General

* Add Athena database for ELB

## 0.46.0

### General

* Add image arch list to ECS app

## 0.45.0

### General

* Add Docker volume map to ECS app

## 0.44.1

### General

* Parameterize CodeBuild data key for ECS app

## 0.44.0

### General

* Embed image build in ECS app

## 0.43.0

### New modules

* CI/CD build for multi-arch image

### General

* Support Fargate for ECS app
* Embedded policy for image permission for CodeBuild role
* Append name for pipe webhook secret
* Hard code no name app fields for ELB target
* Lifecycle create before destroy for roles and policies
* Name map support for append and prepend

## 0.42.0

### General

* Consolidate `app/ecr_repo_mirror` from `ecr/repo_mirror` and `app/ecr_mirror` 
* Improve parameterization of Fargate cluster

## 0.41.0

### General

* Add support for NLB
* Add default SG rule for internal OpenVPN

## 0.40.0

### General

* Per-stage domain mapping for API Gateway
* Embed log group and policy in Step Function

## 0.39.1

### General

* Clarify names for builds

## 0.39.0

### General

* Improve parameterization and name handling for CDN modules

## 0.38.0

### New modules

* Default VPC

### General

* OpenVPN instance allows only internal SSH by default
* Params for reduced privilege for Batch job
* Remove standard ACL permissions for S3 policies
* Require metadata V2 for launch template by default
* Params for reduced privilege for ECS task
* Elasticache backup enabled by default
* ELB security groups limited to internal testing access
* S3 CloudTrail logging
* S3 server access logging
* Remove default world-accessible HTTP-alt, SSH security groups

## 0.37.0

### New modules

* Elasticache cluster
* Elasticache parameter group
* Elasticache subnet group

### General

* Default security groups for Redis and Memcached
* Example for ECS configuration

## 0.36.0

### New modules

* IAM policy for Bedrock models and jobs

### General

* Add key pair for ECS app

## 0.35.1

### General

* Add client timeouts to Cognito pool

## 0.35.0

### General

* Improve all default templates for Cognito

## 0.34.0

### General

* Create full revision spec for ECS app
* Improve default subject for Cognito user pool validation email
* Improve handling of Cognito data for ELB
* Standardize name usage for RDS
* Add special character list for random password
* Example for ECS app
* Example for RDS and Cognito pool
* Example for SES email

## 0.33.0

### General

* Make DNS optional for CDN

## 0.32.0

### General

* Streamline API for ECS app

## 0.31.1

### General

* Add data key and format to pipe stack

## 0.31.0

### General

* Regularize CI/CD pipe stack

## 0.30.1

### Bugfix

* Fix condition for context in CI/CD name

## 0.30.0

* ECS application
* CI/CD deployment group

### General

* Regularize CI/CD build names
* Add deploy roles to CI/CD IAM app
* Support build and deploy for embedded pipe

## 0.29.0

### New modules

* CI/CD deployment app
* CI/CD deployment config
* CI/CD embedded pipe

### General

* Add alarm config for ECS service
* ELB default listeners now mapped by protocol and port
* Enforce lowercase names
* Add HTTP alt to default security group map

## 0.28.0

### New modules

* ELB listener
* ELB Listener certificate
* ELB load balancer
* ELB target group

### General

* Retool role policy parameters
* Add support for ELB to ASG and ECS cluster
* Expand parameterization of ECS service
* Embed role and log group in ECS task
* Tighten default host memory for ECS task
* Conform Python scripts to strict type checking

## 0.27.0

### New modules

* Config AWS account
* Password policy

### General

* Add entry point for Batch job
* Add environment variables for CI/Cd build
* Add email and MFA config for COgnito user pool
* Expand parameterization for log group
* Add script for generating variables and locals for new module
* Tighten host memory default for ECS tasks
* Support ELB logging in S3 policy
* Add DMARC for SES identity
* Add internal HTTP to default security groups

## 0.26.0

### New modules

* RDS proxy

## 0.25.0

### General

* Support parallel stages for web app

## 0.24.0

### General

* Update Batch compute for obsolete attribute
* Add schema for Cognito

## 0.23.0

### New modules

* Lambda permission

### General

* Add lambda triggers for Cognito user pool

## 0.22.1

### Bugfix

* Workaround for validations for certs with SANs

## 0.22.0

### General

* Support subject alternate names for certs
* Include AP policy for buckets by default

### Bugfix

* CDN FQDN now supports dashes
* Re-create Codepipeline webhook on connection change

## 0.21.0

### General

* Flatten secret data

## 0.20.0

### New modules

* EC2 key pair

## 0.19.0

### New modules

* Application for OpenVPN instance
* IAM role for EC2 instance

### General

* Uplift stage logs into API Gateway Stage module
* Update EC2 user data to AL2023
* Remove unnecessary log policy from API Gateway role

## 0.18.1

### New modules

* IAM app for EC2

### General

* Support suppressing sensitive user data in outputs
* Regularize name handling for roles

### Bugfix

* Fixed some kebob-case keys
* Fixed cert challenge keys depending on post-apply values

## 0.18.0

### General

* Add policy mapping to base role

## 0.17.0

### New modules

* DNS record
* EC2 auto scaling group
* EC2 elastic IP
* EC2 network interface

### General

* Enforce resource key case convention
* Standardized DNS usage

## 0.16.0

### General

* Enforce snake case for resource keys
* Add default lambda policy for ECR repos

### Bugfix

* Move script now supports spaces in resource names

## 0.15.0

### New modules

* CDN public key
* CDN public key group
* Random TLS key

### General

* Added trusted keys to CDN
* Added support for JSON params in SSM
* Fix Cognito pool without custom domain
* Add support for initial value in secret

## 0.14.0

### New modules

* Cache policy for CDN
* Origin request policy for CDN
* CI/CD remote host
* CI/CD remote connection

### General

* Added support for removing app context from names
* Moved cdn/distribution from cdn
* Moved iam/policy/managed from iam/policy_managed
* Moved iam/policy/map from iam/policy_map
* Moved iam/policy/name_map from iam/policy_name_map
* Removed obsolete iam/assume_role_map
* RDS instance now embeds a random password secret

## 0.13.0

### New modules

* Role for CodePipeline
* Random password
* Secret initialization map
* Secret with random initialization

### General

* Update default CodePipeline to V2
* Added secret for CodePipe webhook
* Collated CDN output by key
* Moved secret/data from secret

### Bugfix

* Fixed dirty plan for empty CDN CORS header lists

## 0.12.1

### Bugfix

* Fix conflict between S3 object ownership and ACL

## 0.12.0

### General

* Fully namespace modules by service

## 0.11.1

### General

* Fix API auth for preflight requests

## 0.11.0

### New modules

* API Gateway API
* API Gateway domain

### General

* Add example for API auth

## 0.10.0

### New modules

* Cognito client app

### Feature

* Add Cognito auth to API stack

### General

* Reorganized Cognito modules into subdirectories to reduce vertical size
* Reorganized event modules into subdirectories to reduce vertical size
* Reorganized pinpoint modules into subdirectories to reduce vertical size
* Reorganized SQS modules into subdirectories to reduce vertical size
* Reorganized SSM modules into subdirectories to reduce vertical size

## 0.9.0

### Feature

* Add response header policy for CDN

### General

* Add example for API Gateway
* Add example for DNS
* Add example for CDN global resources

## 0.8.0

### Feature

* Add embedded policy to Step Function
* Add embedded policy to Lambda

### General

* Reorganized CI/CD modules into subdirectories to reduce vertical size
* Reorganized ECS modules into subdirectories to reduce vertical size

## 0.7.0

### Feature

* Added service designation for API Gateway integration
* Removed certificate from API Gateway. Cert is now passed in DNS data.

### Bugfix

* Name map no longer replaces punctuation in suffixes. This fixes ".fifo" -> "-fifo" conversion for SQS

### General

* Reorganized API Gateway modules into subdirectories to reduce vertical size
* Local config now uses sensitive file to avoid large diffs

## 0.6.0

### General

* Moved IAM modules into subdirectories to reduce vertical size

## 0.5.0

### New modules

* API Gateway authorizer
* Cognito user pool
* Mobile Analytics IAM app
* Mobile Analytics IAM policy
* Pinpoint app
* Pinpoint email channel
* Pinpoint SMS channel
* SES configuration set
* SES domain identity
* SES email identity
* SMS account

### General

* Module template
* More attributes for DynamoDB table
* More examples
* Update compute defaults to AL 2023
* Uplift archive handling into Lambda function

## 0.4.0

### New modules

* Lambda function
* Dead letter queue
* Event alert

### General

* Improved handling of custom policies for embedded roles

## 0.3.0

### New modules

* RDS policy
* S3 access point
* S3 event rules and targets
* Systems Manager secret
* Systems Manager secret policy

### General

* AWS provider version 5 support
* ECS env file support
* Scaling tightened for Batch/ECS host memory

## 0.2.0

### General

* Level-sets implementation paradigm

## 0.1.0

### General

* Initial public release
