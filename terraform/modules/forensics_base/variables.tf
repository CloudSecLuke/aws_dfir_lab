variable "name_prefix" {
  description = "Prefix used for naming resources."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the quarantine security group should be created."
  type        = string
}

variable "kms_key_arn" {
  description = "Optional KMS key ARN for S3 encryption."
  type        = string
  default     = null
}

variable "log_bucket_name" {
  description = "Optional S3 bucket name to store access logs."
  type        = string
  default     = null
}

variable "glacier_transition_days" {
  description = "Days before evidentiary objects transition to Glacier storage."
  type        = number
  default     = 30
}

variable "allowed_account_arns" {
  description = "List of AWS account ARNs permitted to access the evidence bucket."
  type        = list(string)
  default     = []
}

variable "evidence_bucket_name" {
  description = "Explicit evidence bucket name override."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to resources."
  type        = map(string)
  default     = {}
}
