variable "region" {
  description = "AWS region to deploy forensic tooling."
  type        = string
  default     = "us-east-1"
}

variable "profile" {
  description = "AWS CLI profile for the forensics account."
  type        = string
}

variable "tags" {
  description = "Common tags to apply."
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "CIDR block for the forensics VPC."
  type        = string
  default     = "10.40.0.0/16"
}

variable "public_subnets" {
  description = "Optional public subnets (typically empty for forensics)."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {}
}

variable "private_subnets" {
  description = "Private subnet mapping for analysis pipelines."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {
    analysis-a = { cidr = "10.40.10.0/24", az = "us-east-1a" }
    analysis-b = { cidr = "10.40.11.0/24", az = "us-east-1b" }
  }
}

variable "kms_key_arn" {
  description = "Optional KMS key for evidence encryption."
  type        = string
  default     = null
}

variable "log_bucket_name" {
  description = "Optional S3 bucket to receive access logs."
  type        = string
  default     = null
}

variable "allowed_account_arns" {
  description = "Account ARNs permitted to access evidence bucket."
  type        = list(string)
  default     = []
}

variable "glacier_transition_days" {
  description = "Days before evidence transitions to Glacier."
  type        = number
  default     = 7
}

variable "evidence_bucket_name" {
  description = "Override evidence bucket name."
  type        = string
  default     = null
}

variable "afo_template_url" {
  description = "S3 URL for the Automated Forensics Orchestrator CloudFormation template."
  type        = string
}

variable "deploy_ec2_workflow" {
  description = "Deploy the EC2 workflow for the orchestrator."
  type        = bool
  default     = true
}

variable "deploy_eks_workflow" {
  description = "Deploy the EKS workflow for the orchestrator."
  type        = bool
  default     = true
}

variable "notification_email" {
  description = "Email address for orchestrator SNS notifications."
  type        = string
}

variable "cross_account_role_name" {
  description = "Role created in this account for other accounts to assume."
  type        = string
  default     = "forensics-acquisition-role"
}

variable "source_account_role_arns" {
  description = "Role ARNs in other accounts authorised to assume acquisition role."
  type        = list(string)
}
