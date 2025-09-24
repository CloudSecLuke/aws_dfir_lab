terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

resource "aws_organizations_organization" "this" {
  feature_set = "ALL"
}

resource "aws_organizations_account" "accounts" {
  for_each = { for acct in var.member_accounts : acct.name => acct }

  name      = each.value.name
  email     = each.value.email
  role_name = coalesce(each.value.role_name, "OrganizationAccountAccessRole")

  lifecycle {
    ignore_changes = [role_name]
  }
}

resource "aws_organizations_policy" "scp_deny_root" {
  name        = "deny-root-user"
  description = "Prevents the use of root credentials except for whitelisted services."
  type        = "SERVICE_CONTROL_POLICY"
  content     = jsonencode({
    Version   = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyRootUser"
        Effect   = "Deny"
        Action   = "*"
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "aws:PrincipalAccount" : var.root_account_id
          }
        }
      }
    ]
  })
}

resource "aws_organizations_policy" "scp_enforce_mfa" {
  name        = "require-mfa"
  description = "Denies actions unless MFA is present for IAM principals."
  type        = "SERVICE_CONTROL_POLICY"
  content     = jsonencode({
    Version   = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyUnlessMFA"
        Effect   = "Deny"
        Action   = "*"
        Resource = "*"
        Condition = {
          BoolIfExists = {
            "aws:MultiFactorAuthPresent" : "false"
          }
        }
      }
    ]
  })
}

resource "aws_organizations_policy_attachment" "root_policies" {
  for_each = {
    deny_root = aws_organizations_policy.scp_deny_root.id
    require_mfa = aws_organizations_policy.scp_enforce_mfa.id
  }

  policy_id = each.value
  target_id = aws_organizations_organization.this.roots[0].id
}

output "account_ids" {
  description = "Map of created account logical names to account IDs"
  value       = { for name, acct in aws_organizations_account.accounts : name => acct.id }
}
