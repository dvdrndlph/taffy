data "aws_caller_identity" "current" {}


###############################################################################
# AMI — looked up dynamically by name
###############################################################################
data "aws_ami" "ivory" {
  most_recent = true
  owners      = [var.ivory_ami_owner]

  filter {
    name   = "name"
    values = [var.ivory_ami_name]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}


###############################################################################
# Key Pair — Have AWS generate this and then use it for ivory.
###############################################################################
resource "tls_private_key" "ivory" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "ivory" {
  key_name   = "ivory"
  public_key = tls_private_key.ivory.public_key_openssh
}


###############################################################################
# VPC
###############################################################################
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "main-vpc"
  }
}


###############################################################################
# Internet Gateway — for ivory EC2 public access
###############################################################################
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main-igw"
  }
}


###############################################################################
# Subnets
###############################################################################

# Public subnet — ivory EC2
resource "aws_subnet" "ivory" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.ivory_subnet_cidr
  availability_zone       = var.ivory_subnet_az
  map_public_ip_on_launch = true

  tags = {
    Name = "ivory-subnet"
  }
}

# Private subnet — Redshift primary
resource "aws_subnet" "redshift_primary" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.redshift_subnet_cidr
  availability_zone       = var.redshift_subnet_az
  map_public_ip_on_launch = false

  tags = {
    Name = "redshift-primary-subnet"
  }
}

# Private subnet — Redshift secondary (different AZ for multi-node)
resource "aws_subnet" "redshift_secondary" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.redshift_secondary_subnet_cidr
  availability_zone       = var.redshift_secondary_subnet_az
  map_public_ip_on_launch = false

  tags = {
    Name = "redshift-secondary-subnet"
  }
}


###############################################################################
# Route Tables
###############################################################################

# Public route table — routes internet traffic via IGW for ivory subnet
resource "aws_route_table" "ivory" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "public-rt"
  }
}

resource "aws_route_table_association" "ivory" {
  subnet_id      = aws_subnet.ivory.id
  route_table_id = aws_route_table.ivory.id
}

# Private route table — Redshift subnets have no internet route
resource "aws_route_table" "redshift" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "private-rt"
  }
}

resource "aws_route_table_association" "redshift_primary" {
  subnet_id      = aws_subnet.redshift_primary.id
  route_table_id = aws_route_table.redshift.id
}

resource "aws_route_table_association" "redshift_secondary" {
  subnet_id      = aws_subnet.redshift_secondary.id
  route_table_id = aws_route_table.redshift.id
}


###############################################################################
# KMS Key — for Redshift encryption
###############################################################################
resource "aws_kms_key" "redshift" {
  description             = "KMS key for Redshift encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}

resource "aws_kms_alias" "redshift" {
  name          = var.redshift_kms_alias
  target_key_id = aws_kms_key.redshift.key_id
}


###############################################################################
# Ivory EC2 — Security Group
###############################################################################
resource "aws_security_group" "ivory_sg" {
  name        = "ivory-sg"
  description = "Security group for EC2 instance"
  vpc_id      = aws_vpc.main.id

  # Self-referencing rule — all traffic within the same SG
  ingress {
    description = "All traffic from self"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  # SSH from anywhere
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "ivory-sg"
  }
}

data "aws_security_group" "default" {
  vpc_id = aws_vpc.main.id
  name   = "default"
}

###############################################################################
# Ivory EC2 — Instance
###############################################################################
resource "aws_instance" "ivory" {
  ami           = data.aws_ami.ivory.id
  instance_type = var.ivory_instance_type
  subnet_id     = aws_subnet.ivory.id
  key_name      = aws_key_pair.ivory.key_name

  vpc_security_group_ids = [
    aws_security_group.ivory_sg.id,
    data.aws_security_group.default.id
  ]
  iam_instance_profile   = aws_iam_instance_profile.db.name

  # Root volume: 8 GB gp3
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 16 
    iops                  = 3000
    throughput            = 125
    delete_on_termination = true
    encrypted             = true
  }

  # Data volume: gp3
  ebs_block_device {
    device_name           = "/dev/sdh"
    volume_type           = "gp3"
    volume_size           = var.ivory_data_volume_size
    iops                  = var.ivory_data_volume_iops
    throughput            = var.ivory_data_volume_throughput
    delete_on_termination = true
    encrypted             = true
  }

  metadata_options {
    http_tokens = "required" # IMDSv2; EC2 Instance Connect supports it
  }

  user_data = <<-EOF
    #!/bin/bash
    mkdir /tmp/ec2-instance-connect
    curl https://amazon-ec2-instance-connect-us-west-2.s3.us-west-2.amazonaws.com/latest/linux_amd64/ec2-instance-connect-2.0.0-6.rhel10.x86_64.rpm -o /tmp/ec2-instance-connect/ec2-instance-connect.rpm
    curl https://amazon-ec2-instance-connect-us-west-2.s3.us-west-2.amazonaws.com/latest/linux_arm64/ec2-instance-connect-selinux-2.0.0-6.noarch.rpm -o /tmp/ec2-instance-connect/ec2-instance-connect-selinux.rpm
    dnf install -y /tmp/ec2-instance-connect/ec2-instance-connect.rpm /tmp/ec2-instance-connect/ec2-instance-connect-selinux.rpm
    systemctl restart sshd
  EOF

  user_data_replace_on_change = true

  tags = {
    Name = "ivory"
  }
}


###############################################################################
# Redshift — Security Group
###############################################################################
resource "aws_security_group" "redshift_sg" {
  name        = "redshift-sg"
  description = "Allow Redshift access from ivory EC2 instance"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Redshift from ivory EC2"
    from_port       = 5439
    to_port         = 5439
    protocol        = "tcp"
    security_groups = [aws_security_group.ivory_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "redshift-sg"
  }
}


###############################################################################
# Redshift — Subnet Group
###############################################################################
resource "aws_redshift_subnet_group" "main" {
  name = "redshift-subnet-group"
  subnet_ids = [
    aws_subnet.redshift_primary.id,
    aws_subnet.redshift_secondary.id
  ]

  tags = {
    Name = "redshift-subnet-group"
  }
}


###############################################################################
# Redshift — S3 Bucket for Audit Logs
###############################################################################
resource "aws_s3_bucket" "redshift_logs" {
  bucket        = "redshift-crdw-audit-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = true

  tags = {
    Name = "redshift-crdw-audit-logs"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "redshift_logs" {
  bucket = aws_s3_bucket.redshift_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "redshift_logs" {
  bucket                  = aws_s3_bucket.redshift_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


###############################################################################
# Redshift — Provisioned Cluster
###############################################################################
resource "aws_redshift_cluster" "main" {
  cluster_identifier = var.redshift_cluster_identifier
  database_name      = "crdw"
  master_username    = var.redshift_master_username
  master_password    = var.redshift_password

  cluster_type    = "multi-node"
  node_type       = var.redshift_node_type
  number_of_nodes = var.redshift_number_of_nodes

  # Networking — Redshift SG only
  cluster_subnet_group_name = aws_redshift_subnet_group.main.name
  vpc_security_group_ids    = [aws_security_group.redshift_sg.id]
  publicly_accessible       = false

  # Encryption
  encrypted  = true
  kms_key_id = aws_kms_key.redshift.arn

  # Backups
  automated_snapshot_retention_period = 7
  preferred_maintenance_window        = "sun:05:00-sun:05:30"

  skip_final_snapshot = var.environment == "prod" ? false : true
  iam_roles = [aws_iam_role.db.arn]

  tags = {
    Environment = var.environment
  }
}

###############################################################################
# Redshift — Audit Logging
###############################################################################
resource "aws_s3_bucket_policy" "redshift_logs" {
  bucket = aws_s3_bucket.redshift_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "RedshiftAuditLogging"
        Effect = "Allow"
        Principal = {
          Service = "redshift.amazonaws.com"
        }
        Action = [
          "s3:PutObject",
          "s3:GetBucketAcl"
        ]
        Resource = [
          aws_s3_bucket.redshift_logs.arn,
          "${aws_s3_bucket.redshift_logs.arn}/*"
        ]
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })
}

resource "aws_redshift_logging" "main" {
  cluster_identifier = aws_redshift_cluster.main.cluster_identifier
  bucket_name        = aws_s3_bucket.redshift_logs.bucket
  s3_key_prefix      = "redshift-logs/"
  depends_on = [aws_s3_bucket_policy.redshift_logs]
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]  # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

###############################################################################
# SQL Server — Instance
###############################################################################
resource "aws_instance" "mssql" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.ms_instance_type  # r8i.32xlarge
  key_name               = aws_key_pair.ivory.key_name
  subnet_id              = aws_instance.ivory.subnet_id
  vpc_security_group_ids = [
    aws_security_group.ivory_sg.id,
    data.aws_security_group.default.id
  ]
  iam_instance_profile   = aws_iam_instance_profile.db.name

  user_data = file("install_sqlserver")

  ebs_block_device {
    device_name           = "/dev/sda1"
    volume_size           = var.ms_data_volume_size
    iops                  = var.ms_data_volume_iops
    throughput            = var.ms_data_volume_throughput
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name        = "mssql"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

