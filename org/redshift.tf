// redshift.tf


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

