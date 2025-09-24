variable "member_accounts" {
  description = "List of organization member accounts to create."
  type = list(object({
    name      = string
    email     = string
    role_name = optional(string)
  }))
}

variable "root_account_id" {
  description = "Management account ID used for SCP conditions."
  type        = string
}
