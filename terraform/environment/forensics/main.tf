terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region  = var.region
  profile = var.profile
}

module "network" {
  source = "../../modules/vpc"

  name       = "forensics-vpc"
  cidr_block = var.vpc_cidr
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
  create_internet_gateway = false
  enable_nat_gateway      = false
  tags = var.tags
}

module "forensics" {
  source = "../../modules/forensics_base"

  name_prefix             = "forensics"
  vpc_id                  = module.network.vpc_id
  kms_key_arn             = var.kms_key_arn
  log_bucket_name         = var.log_bucket_name
  allowed_account_arns    = var.allowed_account_arns
  glacier_transition_days = var.glacier_transition_days
  evidence_bucket_name    = var.evidence_bucket_name
  tags                    = var.tags
}

locals {
  evidence_bucket_arn = format("arn:aws:s3:::%s", module.forensics.evidence_bucket_name)
}

resource "aws_cloudformation_stack" "afo" {
  name          = "aws-afo-ec2-eks"
  template_url  = var.afo_template_url
  capabilities  = ["CAPABILITY_NAMED_IAM"]

  parameters = {
    ArtifactBucketName      = module.forensics.evidence_bucket_name
    DeployAmazonEC2Workflow = var.deploy_ec2_workflow ? "Yes" : "No"
    DeployAmazonEKSWorkflow = var.deploy_eks_workflow ? "Yes" : "No"
    NotificationEmail       = var.notification_email
  }

  tags = var.tags
}

resource "aws_iam_role" "acquisition_target" {
  name               = var.cross_account_role_name
  assume_role_policy = data.aws_iam_policy_document.target_assume_role.json
  tags               = var.tags
}

data "aws_iam_policy_document" "target_assume_role" {
  statement {
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = var.source_account_role_arns
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role_policy" "acquisition_permissions" {
  name = "forensics-acquisition"
  role = aws_iam_role.acquisition_target.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Snapshot"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:CreateSnapshot",
          "ec2:CopySnapshot",
          "ec2:DescribeSnapshots",
          "ec2:DescribeVolumes",
          "ec2:CreateTags",
          "ec2:DescribeImages",
          "ec2:RegisterImage"
        ]
        Resource = "*"
      },
      {
        Sid    = "S3Evidence"
        Effect = "Allow"
        Action = ["s3:PutObject", "s3:GetObject", "s3:ListBucket"]
        Resource = [
          local.evidence_bucket_arn,
          "${local.evidence_bucket_arn}/*"
        ]
      }
    ]
  })
}

output "quarantine_security_group_id" {
  value       = module.forensics.quarantine_security_group_id
  description = "ID of the quarantine security group for isolation workflows."
}

output "evidence_bucket_name" {
  value       = module.forensics.evidence_bucket_name
  description = "Evidence bucket name for artifact storage."
}
