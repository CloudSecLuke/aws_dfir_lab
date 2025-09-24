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

  name       = "prod-lab-vpc"
  cidr_block = var.vpc_cidr
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
  private_route_tables = {
    app  = { nat_index = 0 }
    data = { nat_index = 0 }
  }
  private_route_table_associations = {
    app-a  = { subnet_key = "app-a", route_table_key = "app" }
    app-b  = { subnet_key = "app-b", route_table_key = "app" }
    data-a = { subnet_key = "data-a", route_table_key = "data" }
    data-b = { subnet_key = "data-b", route_table_key = "data" }
  }
  enable_nat_gateway  = true
  nat_gateway_subnets = ["edge-a"]
  tags                = var.tags
}

resource "aws_security_group" "lab_instances" {
  name        = "prod-lab-tier"
  description = "Allows limited inbound between lab instances."
  vpc_id      = module.network.vpc_id

  ingress {
    description = "Allow RDP from bastion"
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = [var.bastion_cidr]
  }

  ingress {
    description = "Allow SSH from bastion"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.bastion_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

resource "aws_instance" "linux_lab" {
  count                 = var.linux_instance_count
  ami                   = var.linux_ami_id
  instance_type         = var.linux_instance_type
  subnet_id             = module.network.private_subnet_ids["app-a"]
  vpc_security_group_ids = [aws_security_group.lab_instances.id]
  iam_instance_profile  = var.instance_profile
  user_data             = file(var.linux_user_data_path)
  tags = merge(var.tags, {
    Name = "lab-linux-${count.index}"
    Role = "lab-linux"
  })
}

resource "aws_instance" "windows_lab" {
  count                 = var.windows_instance_count
  ami                   = var.windows_ami_id
  instance_type         = var.windows_instance_type
  subnet_id             = module.network.private_subnet_ids["app-b"]
  vpc_security_group_ids = [aws_security_group.lab_instances.id]
  iam_instance_profile  = var.instance_profile
  get_password_data     = true
  user_data             = file(var.windows_user_data_path)
  tags = merge(var.tags, {
    Name = "lab-windows-${count.index}"
    Role = "lab-windows"
  })
}

resource "aws_iam_role" "isolation_target" {
  name               = var.isolation_role_name
  assume_role_policy = data.aws_iam_policy_document.isolation_trust.json
  tags               = var.tags
}

data "aws_iam_policy_document" "isolation_trust" {
  statement {
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = var.security_account_role_arns
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role_policy" "isolation_permissions" {
  name = "dfir-isolation"
  role = aws_iam_role.isolation_target.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SecurityGroupIsolation"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeNetworkInterfaces",
          "ec2:ModifyNetworkInterfaceAttribute"
        ]
        Resource = "*"
      },
      {
        Sid    = "SnapshotVolumes"
        Effect = "Allow"
        Action = [
          "ec2:CreateSnapshot",
          "ec2:DescribeVolumes",
          "ec2:DescribeSnapshots",
          "ec2:CreateTags"
        ]
        Resource = "*"
      }
    ]
  })
}

output "isolation_role_arn" {
  value       = aws_iam_role.isolation_target.arn
  description = "Role ARN assumed by the isolation Lambda."
}
