variable "region" {
  description = "AWS region for security automation."
  type        = string
  default     = "us-east-1"
}

variable "profile" {
  description = "AWS CLI profile tied to the security account."
  type        = string
}

variable "tags" {
  description = "Tags applied to security resources."
  type        = map(string)
  default     = {}
}

variable "lambda_role_name" {
  description = "Name of the IAM role used by the isolation Lambda."
  type        = string
  default     = "dfir-isolation-lambda-role"
}

variable "target_account_role_arns" {
  description = "Role ARNs in other accounts that Lambda can assume."
  type        = list(string)
  default     = []
}

variable "event_bus_name" {
  description = "Name for the custom EventBridge bus."
  type        = string
  default     = "dfir-automation-bus"
}

variable "lambda_function_name" {
  description = "Name of the isolation Lambda function."
  type        = string
  default     = "dfir-auto-isolate"
}

variable "assume_role_arn" {
  description = "Role ARN in the production account that Lambda uses for isolation actions."
  type        = string
}

variable "quarantine_security_group_id" {
  description = "Security group ID applied during isolation."
  type        = string
}

variable "snapshot_tag_key" {
  description = "Tag key applied to snapshots created by automation."
  type        = string
  default     = "dfir:Snapshot"
}

variable "snapshot_tag_value" {
  description = "Tag value applied to snapshots created by automation."
  type        = string
  default     = "auto"
}
