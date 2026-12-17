# Project
variable "project_name" {
  description = "What are we doing here?"
  type        = string
  default     = "crdw"
}

variable "environment" {
  description = "Where we are in the march from dev through staging to test"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

# Networking
variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "ivory_subnet_cidr" {
  description = "CIDR block for the ivory EC2 subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "ivory_subnet_az" {
  description = "Availability zone for the ivory EC2 subnet"
  type        = string
  default     = "us-east-1c"
}

variable "redshift_subnet_cidr" {
  description = "CIDR block for the primary Redshift subnet"
  type        = string
  default     = "10.0.2.0/24"
}

variable "redshift_subnet_az" {
  description = "Availability zone for the primary Redshift subnet"
  type        = string
  default     = "us-east-1c"
}

variable "redshift_secondary_subnet_cidr" {
  description = "CIDR block for the secondary Redshift subnet"
  type        = string
  default     = "10.0.3.0/24"
}

variable "redshift_secondary_subnet_az" {
  description = "Availability zone for the secondary Redshift subnet"
  type        = string
  default     = "us-east-1b"
}

# Ivory EC2
variable "ivory_ami_name" {
  description = "Name filter used to look up the AMI for the ivory EC2 instance (supports wildcards)"
  type        = string
  default     = "al2023-ami-2023.*-x86_64"
}

variable "ivory_ami_owner" {
  description = "Owner of the AMI — 'self', 'amazon', 'aws-marketplace', or an account ID"
  type        = string
  default     = "amazon"
}

variable "ivory_instance_type" {
  description = "Instance type for the ivory EC2 instance"
  type        = string
  default     = "r8i.24xlarge"
}

variable "ivory_root_volume_size" {
  description = "Size of the ivory EC2 root volume in GB"
  type        = number
  default     = 32
}

variable "ivory_root_volume_iops" {
  description = "IOPS for the ivory EC2 root volume"
  type        = number
  default     = 4000
}

variable "ivory_root_volume_throughput" {
  description = "Throughput in MB/s for the ivory EC2 root volume (gp3 max: 1000)"
  type        = number
  default     = 1000
}

variable "ivory_data_volume_size" {
  description = "Size of the ivory EC2 data volume in GB"
  type        = number
  default     = 8000
}

variable "ivory_data_volume_iops" {
  description = "IOPS for the ivory EC2 data volume"
  type        = number
  default     = 4000
}

variable "ivory_data_volume_throughput" {
  description = "Throughput in MB/s for the ivory EC2 data volume (gp3 max: 1000)"
  type        = number
  default     = 1000
}

# SQL Server (mssql) EC2
variable "ms_instance_type" {
  description = "Instance type for the SQL Server EC2 instance"
  type        = string
  default     = "r8i.24xlarge"
}

variable "ms_root_volume_size" {
  description = "Size of the SQL Server EC2 root volume in GB"
  type        = number
  default     = 32
}

variable "ms_root_volume_iops" {
  description = "IOPS for the SQL Server EC2 data volume"
  type        = number
  default     = 4000
}

variable "ms_root_volume_throughput" {
  description = "Throughput in MB/s for the SQL Server EC2 root volume (gp3 max: 1000)"
  type        = number
  default     = 1000
}

variable "ms_data_volume_size" {
  description = "Size of the SQL Server EC2 data volume in GB"
  type        = number
  default     = 8000
}

variable "ms_data_volume_iops" {
  description = "IOPS for the SQL Server EC2 data volume"
  type        = number
  default     = 4000
}

variable "ms_data_volume_throughput" {
  description = "Throughput in MB/s for the SQL Server EC2 data volume (gp3 max: 1000)"
  type        = number
  default     = 1000
}

# Redshift
variable "redshift_cluster_identifier" {
  description = "Unique identifier for the Redshift cluster"
  type        = string
  default     = "my-redshift-cluster"
}

variable "redshift_node_type" {
  description = "Node type for the Redshift cluster"
  type        = string
  default     = "ra3.xlplus"
}

variable "redshift_number_of_nodes" {
  description = "Number of nodes in the Redshift cluster"
  type        = number
  default     = 2
}

variable "redshift_master_username" {
  description = "Master username for the Redshift cluster"
  type        = string
  default     = "admin"
}

variable "redshift_password" {
  description = "Master password for the Redshift cluster"
  type        = string
  sensitive   = true
}

variable "redshift_kms_alias" {
  description = "KMS key alias for Redshift encryption"
  type        = string
  default     = "alias/redshift-crdw"
}

