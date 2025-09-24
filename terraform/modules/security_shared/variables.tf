variable "name_prefix" {
  description = "Prefix for naming IAM and EventBridge resources."
  type        = string
}

variable "lambda_role_name" {
  description = "Name of the IAM role assumed by the isolation Lambda."
  type        = string
  default     = "dfir-isolation-lambda-role"
}

variable "target_account_role_arns" {
  description = "List of role ARNs in other accounts that the Lambda can assume."
  type        = list(string)
  default     = []
}

variable "isolation_lambda_arn" {
  description = "ARN of the isolation Lambda function. Leave null to skip target wiring."
  type        = string
  default     = null
}

variable "event_bus_name" {
  description = "Name for the dedicated EventBridge event bus."
  type        = string
  default     = "dfir-automation-bus"
}

variable "tags" {
  description = "Tags applied to resources."
  type        = map(string)
  default     = {}
}
