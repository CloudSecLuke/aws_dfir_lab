terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.3.0"
    }
  }
}

provider "aws" {
  region  = var.region
  profile = var.profile
}

module "security_shared" {
  source = "../../modules/security_shared"

  name_prefix              = "security"
  lambda_role_name         = var.lambda_role_name
  target_account_role_arns = var.target_account_role_arns
  isolation_lambda_arn     = null
  event_bus_name           = var.event_bus_name
  tags                     = var.tags
}

data "archive_file" "isolation_lambda" {
  type        = "zip"
  source_dir  = "${path.root}/../../python/isolation_lambda"
  output_path = "${path.module}/isolation_lambda.zip"
}

resource "aws_lambda_function" "isolation" {
  function_name    = var.lambda_function_name
  filename         = data.archive_file.isolation_lambda.output_path
  source_code_hash = data.archive_file.isolation_lambda.output_base64sha256
  role             = module.security_shared.lambda_role_arn
  handler          = "main.handler"
  runtime          = "python3.11"
  timeout          = 900
  memory_size      = 1024

  environment {
    variables = {
      TARGET_ROLE_ARN           = var.assume_role_arn
      QUARANTINE_SECURITY_GROUP = var.quarantine_security_group_id
      SNAPSHOT_TAG_KEY          = var.snapshot_tag_key
      SNAPSHOT_TAG_VALUE        = var.snapshot_tag_value
      EVENT_BUS_NAME            = module.security_shared.event_bus_name
    }
  }

  tags = var.tags
}

resource "aws_lambda_permission" "allow_events" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.isolation.function_name
  principal     = "events.amazonaws.com"
  source_arn    = module.security_shared.guardduty_rule_arn
}

resource "aws_cloudwatch_event_target" "lambda_target" {
  rule           = module.security_shared.guardduty_rule_name
  event_bus_name = module.security_shared.event_bus_name
  target_id      = "dfirIsolationHandler"
  arn            = aws_lambda_function.isolation.arn
}

resource "aws_cloudwatch_event_rule" "manual_trigger" {
  name           = "dfir-lab-manual-trigger"
  description    = "Manually trigger isolation via EventBridge."
  event_bus_name = module.security_shared.event_bus_name

  event_pattern = jsonencode({
    source = ["custom.dfirlab"],
    detail_type = ["ManualIsolation"]
  })
}

resource "aws_cloudwatch_event_target" "manual_lambda" {
  rule           = aws_cloudwatch_event_rule.manual_trigger.name
  event_bus_name = module.security_shared.event_bus_name
  target_id      = "dfirManualIsolation"
  arn            = aws_lambda_function.isolation.arn
}
