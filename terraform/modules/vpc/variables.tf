variable "name" {
  description = "Base name for the VPC and its resources."
  type        = string
}

variable "cidr_block" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "public_subnets" {
  description = "Map of public subnet definitions keyed by label."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {}
}

variable "private_subnets" {
  description = "Map of private subnet definitions keyed by label."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {}
}

variable "private_route_tables" {
  description = "Map of private route tables keyed by label with optional NAT index."
  type = map(object({
    nat_index = optional(number, 0)
  }))
  default = {}
}

variable "private_route_table_associations" {
  description = "Map associating private subnets with route tables."
  type = map(object({
    subnet_key       = string
    route_table_key  = string
  }))
  default = {}
}

variable "create_internet_gateway" {
  description = "Whether to create an internet gateway."
  type        = bool
  default     = true
}

variable "enable_nat_gateway" {
  description = "Whether to create a NAT gateway for private subnets."
  type        = bool
  default     = false
}

variable "nat_gateway_subnets" {
  description = "List of public subnet keys where NAT gateways should live."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Common tags applied to resources."
  type        = map(string)
  default     = {}
}
