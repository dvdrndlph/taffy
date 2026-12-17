data "aws_caller_identity" "current" {}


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
# Internet Gateway — for public access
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


