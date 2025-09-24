terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

locals {
  bucket_name = coalesce(var.evidence_bucket_name, "${var.name_prefix}-evidence-${data.aws_caller_identity.current.account_id}")
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

resource "aws_security_group" "quarantine" {
  name        = "Quarantine"
  description = "Isolates compromised instances by denying all traffic."
  vpc_id      = var.vpc_id

  revoke_rules_on_delete = true

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(var.tags, {
    Name = "Quarantine"
    Purpose = "dfir-isolation"
  })
}

resource "aws_vpc_security_group_ingress_rule" "quarantine_deny_in" {
  security_group_id = aws_security_group.quarantine.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "Explicit deny placeholder"
}

resource "aws_vpc_security_group_egress_rule" "quarantine_deny_out" {
  security_group_id = aws_security_group.quarantine.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "Explicit deny placeholder"
}

resource "aws_s3_bucket" "evidence" {
  bucket = local.bucket_name
  bucket_prefix = null
  force_destroy = false

  object_lock_enabled = true

  tags = merge(var.tags, {
    Name = local.bucket_name
    Purpose = "dfir-evidence"
  })
}

resource "aws_s3_bucket_versioning" "evidence" {
  bucket = aws_s3_bucket.evidence.id
  versioning_configuration {
    status = "Enabled"
    mfa_delete = "Disabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "evidence" {
  bucket = aws_s3_bucket.evidence.id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.kms_key_arn
      sse_algorithm     = var.kms_key_arn != null ? "aws:kms" : "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "evidence" {
  bucket = aws_s3_bucket.evidence.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_logging" "evidence" {
  count  = var.log_bucket_name != null ? 1 : 0
  bucket = aws_s3_bucket.evidence.id

  target_bucket = var.log_bucket_name
  target_prefix = "s3-access-logs/"
}

resource "aws_s3_bucket_lifecycle_configuration" "evidence" {
  bucket = aws_s3_bucket.evidence.id

  rule {
    id     = "glacier-vault-lock"
    status = "Enabled"

    filter {}

    transition {
      days          = var.glacier_transition_days
      storage_class = "GLACIER"
    }
  }
}

resource "aws_s3_bucket_policy" "evidence" {
  bucket = aws_s3_bucket.evidence.id
  policy = data.aws_iam_policy_document.evidence_access.json
}

data "aws_iam_policy_document" "evidence_access" {
  statement {
    sid    = "AllowOrgAccounts"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:ListBucket"
    ]

    principals {
      type        = "AWS"
      identifiers = var.allowed_account_arns
    }

    resources = [
      aws_s3_bucket.evidence.arn,
      "${aws_s3_bucket.evidence.arn}/*"
    ]
  }
}

output "quarantine_security_group_id" {
  description = "ID of the Quarantine security group."
  value       = aws_security_group.quarantine.id
}

output "evidence_bucket_name" {
  description = "Name of the evidence S3 bucket."
  value       = aws_s3_bucket.evidence.id
}
