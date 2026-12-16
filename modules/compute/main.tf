terraform {
  required_version = ">= 1.10.0"

  backend "s3" {}

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "account_id" {
  type = string
}

provider "aws" {
  region              = "us-east-1"
  allowed_account_ids = [var.account_id]
}

variable "vpc_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t4g.nano"
}

variable "ami_id" {
  description = "Pinned Amazon Linux 2023 ARM64 image in us-east-1"
  type        = string
}

resource "aws_iam_role" "ec2" {
  name = "homelab-dev-ec2-ssm"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ec2" {
  name = "homelab-dev-ec2-ssm"
  role = aws_iam_role.ec2.name
}

resource "aws_security_group" "ec2" {
  name_prefix = "homelab-dev-ec2-"
  description = "SSM-managed EC2 with no inbound access"
  vpc_id      = var.vpc_id

  tags = {
    Name = "homelab-dev-ec2"
  }
}

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS for SSM and package repositories"
}

resource "aws_instance" "homelab" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.ec2.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name      = "homelab-dev-ec2"
    Project   = "homelab"
    ManagedBy = "OpenTofu"
  }

  depends_on = [
    aws_iam_role_policy_attachment.ssm
  ]
}

output "instance_id" {
  value = aws_instance.homelab.id
}

output "public_ip" {
  value = aws_instance.homelab.public_ip
}

output "ami_id" {
  value = aws_instance.homelab.ami
}

output "iam_role_name" {
  value = aws_iam_role.ec2.name
}
