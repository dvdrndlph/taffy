// main.tf

variable "region" {
  type = string
  description = "The region where the magic happens"
  default = "us-east-1"
  nullable = false
}

variable "zone" {
  type = string
  description = "The availability zone where the magic happens"
  default = "us-east-1a"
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

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
}

resource "aws_s3_bucket" "example" {
  bucket = "my-unique-opentofu-test-bucket-12345"
}

// resource "aws_security_group" "ivory"
resource "aws_instance" "ivory" {
  ami = data.aws_ami.amazon_linux.id
  instance_type = "r8i.48xlarge"
  tags = {
    Name = "ivory"
  }
}

resource "aws_ebs_volume" "ivory" {
  region = var.region
  availability_zone = var.zone
  type = "gp3"
  size = 16000
  throughput = 1000
  iops = 16000
  tags = {
    Name = "ebs_ivory"
  }
}

resource "aws_volume_attachment" "ebs_att" {
  device_name = "/dev/sdh"
  volume_id   = aws_ebs_volume.ivory.id
  instance_id = aws_instance.ivory.id
}


resource "aws_redshift_cluster" "example" {
  availability_zone  = var.zone
  cluster_identifier = "crdw-redshift-cluster"
  cluster_type       = "multi-node"
  database_name      = "crdw"
  master_username    = "redshifter"
  master_password    = "R3d_And_$h1fty"
  node_type          = "ra3.4xlarge"
  number_of_nodes    = 2
  port               = 5439
  tags = {
    Name = "shifty"
  }
}
