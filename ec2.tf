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

data "aws_ami" "mssql" {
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
# Key Pair — Have AWS generate this and then use it db server access.
###############################################################################
resource "tls_private_key" "db" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "db" {
  key_name   = "ivory"
  public_key = tls_private_key.db.public_key_openssh
}


###############################################################################
# Ivory EC2 — Instance
###############################################################################
resource "aws_instance" "ivory" {
  ami           = data.aws_ami.ivory.id
  instance_type = var.ivory_instance_type
  subnet_id     = aws_subnet.ivory.id
  key_name      = aws_key_pair.db.key_name

  vpc_security_group_ids = [
    aws_security_group.ivory_sg.id,
    data.aws_security_group.default.id
  ]
  iam_instance_profile   = aws_iam_instance_profile.db.name

  # Root volume: 8 GB gp3
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.ivory_root_volume_size
    iops                  = var.ivory_root_volume_iops
    throughput            = var.ivory_root_volume_throughput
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

  user_data = <<EOF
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
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}


###############################################################################
# SQL Server — Instance
###############################################################################
resource "aws_instance" "mssql" {
  ami                    = data.aws_ami.mssql.id
  instance_type          = var.ms_instance_type  # r8i.32xlarge
  key_name               = aws_key_pair.db.key_name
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

