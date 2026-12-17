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

