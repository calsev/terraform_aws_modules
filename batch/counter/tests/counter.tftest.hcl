# A standalone counter: named through the name map, its total defaulted.

mock_provider "awscc" {
  override_during = plan
  mock_resource "awscc_batch_consumable_resource" {
    defaults = {
      consumable_resource_arn = "arn:aws:batch:us-east-1:123456789012:consumable-resource/test"
    }
  }
}

variables {
  counter_map = {
    index_write = { total = 5 }
    single      = {}
  }
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-east-1"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "data-test-"
    resource_name_suffix           = "-dev-usea1"
    service_resource_access_action = {}
    tags                           = { Owner = "test" }
  }
}

run "counters_are_named_sized_and_replenishable" {
  command = plan

  assert {
    condition     = output.data["index_write"].name == "data-test-index-write-dev-usea1" && output.data["index_write"].total == 5
    error_message = "A counter must be named through the name map and keep its total."
  }
  assert {
    condition     = output.data["single"].total == 1 && awscc_batch_consumable_resource.this_counter["single"].total_quantity == 1
    error_message = "A counter without a total must take counter_total_default."
  }
  assert {
    condition     = alltrue([for v in awscc_batch_consumable_resource.this_counter : v.resource_type == "REPLENISHABLE"])
    error_message = "Counters must be replenishable."
  }
  assert {
    condition     = output.data["single"].arn == "arn:aws:batch:us-east-1:123456789012:consumable-resource/test" && output.data["single"].tags["Owner"] == "test"
    error_message = "A counter's data must carry its ARN and the standard tags."
  }
}
