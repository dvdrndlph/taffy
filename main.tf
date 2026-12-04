// main.tf

variable "environment" {
  description = "Environment name (dev, staging, production)"
  type        = string
  default = "production"
}

variable "region" {
  type = string
  description = "The region where the magic happens"
  default = "us-east-1"
  nullable = false
}

variable "zone" {
  type = string
  description = "The availability zone where the magic happens"
  default = "us-east-1c"
  nullable = false
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# Get the latest AL2023 AMI for the instance architecture
data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "tls_private_key" "ivory" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "ivory" {
  key_name   = "ivory-key-pair"
  public_key = tls_private_key.ivory.public_key_openssh
}

resource "aws_security_group" "ec2_sg" {
  name        = "ec2-security-group"
  description = "Security group for EC2 instance"

  ingress {
    protocol  = -1
    self      = true
    from_port = 0
    to_port   = 0
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_from_anywhere" {
  security_group_id = aws_security_group.ec2_sg.id
  cidr_ipv4 = "0.0.0.0/0"
  ip_protocol      = "tcp"
  from_port        = 22
  to_port          = 22
}

resource "aws_instance" "ivory" {
  ami = data.aws_ssm_parameter.ami.value
  availability_zone = var.zone
  instance_type = "r8i.32xlarge"
  key_name = aws_key_pair.ivory.key_name
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  tags = {
    Name = "ivory"
  }
}

resource "aws_ebs_volume" "ivory" {
  availability_zone = var.zone
  iops = 80000
  region = var.region
  size = 8000 # 16000
  throughput = 2000
  type = "gp3"
  tags = {
    Name = "ebs_ivory"
  }
}

resource "aws_volume_attachment" "ebs_att" {
  device_name = "/dev/sdh"
  volume_id   = aws_ebs_volume.ivory.id
  instance_id = aws_instance.ivory.id
}

variable "cluster_id" {
  description = "Identifier for the Redshift cluster"
  type        = string
  default     = "crdw-redshift-cluster"
}

resource "aws_redshift_cluster" "red" {
  availability_zone   = var.zone
  cluster_identifier  = var.cluster_id
  cluster_type        = "multi-node"
  database_name       = "crdw"
  master_username     = "redshifter"
  master_password     = "R3d_And_$h1fty"
  node_type           = "ra3.4xlarge"
  number_of_nodes     = 2
  port                = 5439
  preferred_maintenance_window = "sun:03:00-sun:04:00"
  automated_snapshot_retention_period = 7
  skip_final_snapshot = true
  tags = {
    Name = "shifty"
  }
  # Prevent accidental destruction
  # lifecycle {
  # prevent_destroy = true
  # }
}

# KMS key for encryption at rest
resource "aws_kms_key" "redshift" {
  description             = "KMS key for Redshift encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Environment = var.environment
  }
}

# S3 bucket for audit logging
resource "aws_s3_bucket" "redshift_logs" {
  bucket = "${var.cluster_id}-audit-logs"
  force_destroy = true

  tags = {
    Environment = var.environment
  }
}

resource "aws_s3_bucket_policy" "redshift_logs" {
  bucket = aws_s3_bucket.redshift_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "redshift.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.redshift_logs.arn
      },
      {
        Effect = "Allow"
        Principal = {
          Service = "redshift.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.redshift_logs.arn}/*"
      }
    ]
  })
}

resource "aws_redshift_logging" "main" {
  cluster_identifier   = aws_redshift_cluster.red.id
  log_destination_type = "s3"
  bucket_name          = aws_s3_bucket.redshift_logs.id
  s3_key_prefix        = "redshift-logs/"
  depends_on           = [aws_s3_bucket_policy.redshift_logs]
}


output "ivory_id" {
  description = "ID of the ivory EC2 instance"
  value       = aws_instance.ivory.id
}

output "ivory_public_ip" {
  description = "Public IP address of the ivory EC2 instance"
  value       = aws_instance.ivory.public_ip
}

output "ivory_public_DNS" {
  description = "Public IP address of the ivory EC2 instance"
  value       = aws_instance.ivory.public_dns
}

output "ivory_public_key" {
  description = "Public key of ivory-key-pair"
  value       = tls_private_key.ivory.public_key_openssh
  sensitive   = true
}

output "ivory_private_key" {
  description = "Private key of ivory-key-pair"
  value       =  tls_private_key.ivory.private_key_pem
  sensitive   = true
}
