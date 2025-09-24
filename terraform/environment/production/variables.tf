variable "region" {
  description = "AWS region to deploy the production lab resources."
  type        = string
  default     = "us-east-1"
}

variable "profile" {
  description = "AWS CLI/SDK profile name for this account."
  type        = string
}

variable "tags" {
  description = "Common tags to apply."
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "CIDR for the production lab VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnets" {
  description = "Public subnet mapping."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {
    edge-a = { cidr = "10.20.0.0/24", az = "us-east-1a" }
    edge-b = { cidr = "10.20.1.0/24", az = "us-east-1b" }
  }
}

variable "private_subnets" {
  description = "Private subnet mapping."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {
    app-a  = { cidr = "10.20.10.0/24", az = "us-east-1a" }
    app-b  = { cidr = "10.20.11.0/24", az = "us-east-1b" }
    data-a = { cidr = "10.20.20.0/24", az = "us-east-1a" }
    data-b = { cidr = "10.20.21.0/24", az = "us-east-1b" }
  }
}

variable "linux_instance_count" {
  description = "Number of Linux lab instances."
  type        = number
  default     = 2
}

variable "linux_instance_type" {
  description = "Linux instance size."
  type        = string
  default     = "t3.large"
}

variable "linux_ami_id" {
  description = "AMI to use for Linux workloads."
  type        = string
}

variable "linux_user_data_path" {
  description = "Path to user data script for Linux instances."
  type        = string
  default     = "../../user-data/linux-bootstrap.sh"
}

variable "windows_instance_count" {
  description = "Number of Windows lab instances."
  type        = number
  default     = 2
}

variable "windows_instance_type" {
  description = "Windows instance size."
  type        = string
  default     = "t3.large"
}

variable "windows_ami_id" {
  description = "AMI to use for Windows workloads."
  type        = string
}

variable "windows_user_data_path" {
  description = "Path to user data script for Windows instances."
  type        = string
  default     = "../../user-data/windows-bootstrap.ps1"
}

variable "instance_profile" {
  description = "Instance profile name to attach to lab instances."
  type        = string
}

variable "bastion_cidr" {
  description = "CIDR from which lab instances permit admin access."
  type        = string
}

variable "isolation_role_name" {
  description = "Name for the cross-account isolation role."
  type        = string
  default     = "IsolationAutomationRole"
}

variable "security_account_role_arns" {
  description = "Role ARNs in the security account allowed to assume the isolation role."
  type        = list(string)
}
