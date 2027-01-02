mock_provider "aws" {}

variables {
  std_map = {
    access_title_map               = {}
    aws_account_id                 = "123456789012"
    aws_region_name                = "us-west-2"
    config_name                    = "test"
    env                            = "dev"
    iam_partition                  = "aws"
    name_replace_regex             = "/[^a-zA-Z0-9-]/"
    resource_name_prefix           = "budget-test-"
    resource_name_suffix           = "-dev"
    service_resource_access_action = {}
    tags                           = {}
  }
}

run "forecast_with_legacy_inputs" {
  command = plan

  variables {
    budget_map = {
      explicit = {
        auto_adjustment_map = {
          forecast = {
            auto_adjust_type                          = "FORECAST"
            historical_lookback_available_period_list = ["1"]
            last_auto_adjust_time                     = "2026-01-01T00:00:00Z"
          }
        }
      }
      inherited = {}
    }
    budget_auto_adjustment_map_default = {
      forecast = {
        auto_adjust_type                          = "FORECAST"
        historical_lookback_available_period_list = ["1"]
        last_auto_adjust_time                     = "2026-01-01T00:00:00Z"
      }
    }
  }

  assert {
    condition = alltrue([
      for key in ["explicit", "inherited"] : aws_budgets_budget.this_budget[key].auto_adjust_data[0].auto_adjust_type == "FORECAST"
    ])
    error_message = "Both explicit and inherited settings must produce a forecast budget."
  }

  assert {
    condition = alltrue([
      for key in ["explicit", "inherited"] : length(setintersection(
        keys(output.data[key].auto_adjustment_map["forecast"]),
        ["last_auto_adjust_time", "historical_lookback_available_period_list"],
      )) == 0
    ])
    error_message = "The removed inputs must be absent from the auto-adjustment output."
  }
}

run "historical_budget_uses_the_configured_period" {
  command = plan

  variables {
    budget_map = {
      historical = {
        auto_adjustment_map = {
          historical = {
            auto_adjust_type                    = "HISTORICAL"
            historical_budget_adjustment_period = 3
          }
        }
      }
    }
  }

  assert {
    condition     = aws_budgets_budget.this_budget["historical"].auto_adjust_data[0].historical_options[0].budget_adjustment_period == 3
    error_message = "The historical block must have the configured period of 3."
  }
}

run "forecast_ignores_a_historical_period" {
  command = plan

  variables {
    budget_map = {
      explicit = {
        auto_adjustment_map = {
          forecast = {
            auto_adjust_type                    = "FORECAST"
            historical_budget_adjustment_period = "3"
          }
        }
      }
      inherited = {}
    }
    budget_auto_adjustment_map_default = {
      forecast = {
        auto_adjust_type                    = "FORECAST"
        historical_budget_adjustment_period = "3"
      }
    }
  }

  assert {
    condition = alltrue([
      for key in ["explicit", "inherited"] : length(aws_budgets_budget.this_budget[key].auto_adjust_data[0].historical_options) == 0
    ])
    error_message = "Forecast budgets must omit the historical block even when a period is set."
  }

  # Typing the period as a number is what rejects nonnumeric values, which
  # expect_failures cannot check. jsonencode tells the number 3 from the string "3".
  assert {
    condition = alltrue([
      for key in ["explicit", "inherited"] : jsonencode(output.data[key].auto_adjustment_map["forecast"].historical_budget_adjustment_period) == "3"
    ])
    error_message = "Both inputs must convert the period to a number."
  }
}

run "fixed_budget_omits_auto_adjustment" {
  command = plan

  variables {
    budget_map = {
      fixed = { limit_amount = 100 }
    }
  }

  assert {
    condition     = length(aws_budgets_budget.this_budget["fixed"].auto_adjust_data) == 0
    error_message = "Fixed budgets must omit the auto-adjustment block."
  }
}
