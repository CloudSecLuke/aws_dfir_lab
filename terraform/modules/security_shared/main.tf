terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

resource "aws_iam_role" "isolation_lambda" {
  name = var.lambda_role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(var.tags, { Purpose = "dfir-auto-isolation" })
}

resource "aws_iam_policy" "isolation_permissions" {
  name        = "${var.name_prefix}-isolation"
  description = "Allows Lambda to quarantine instances and manage snapshots."

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AssumeIsolationRole"
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Resource = var.target_account_role_arns
      },
      {
        Sid    = "Logs"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "isolation_policy" {
  role       = aws_iam_role.isolation_lambda.name
  policy_arn = aws_iam_policy.isolation_permissions.arn
}

resource "aws_cloudwatch_event_bus" "dfir" {
  name = var.event_bus_name
  tags = var.tags
}

resource "aws_cloudwatch_event_rule" "guardduty_findings" {
  name           = "${var.name_prefix}-guardduty-findings"
  description    = "Routes GuardDuty and Security Hub findings to the DFIR workflow."
  event_bus_name = aws_cloudwatch_event_bus.dfir.name
  event_pattern = jsonencode({
    source = ["aws.guardduty", "aws.securityhub"],
    detail_type = ["GuardDuty Finding", "Security Hub Findings - Imported"]
  })
}

resource "aws_cloudwatch_event_target" "guardduty_lambda" {
  count         = var.isolation_lambda_arn == null ? 0 : 1
  rule          = aws_cloudwatch_event_rule.guardduty_findings.name
  event_bus_name = aws_cloudwatch_event_bus.dfir.name
  target_id     = "dfirIsolationHandler"
  arn           = var.isolation_lambda_arn
}

output "lambda_role_arn" {
  value       = aws_iam_role.isolation_lambda.arn
  description = "IAM role ARN for the isolation Lambda."
}

output "event_bus_name" {
  value       = aws_cloudwatch_event_bus.dfir.name
  description = "EventBridge bus for DFIR automation."
}

output "guardduty_rule_name" {
  value       = aws_cloudwatch_event_rule.guardduty_findings.name
  description = "Name of the GuardDuty forwarding rule."
}

output "guardduty_rule_arn" {
  value       = aws_cloudwatch_event_rule.guardduty_findings.arn
  description = "ARN of the GuardDuty forwarding rule."
}
