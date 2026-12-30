variable "pool_lambda_trigger_map_default" {
  type = map(string)
}

variable "pool_map" {
  type        = any
  description = "Passed to the module; a trigger ARN of \"unknown\" is replaced by an ARN known only after apply"
}

variable "std_map" {
  type = any
}
