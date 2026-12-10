# Security policy for prime s3 storage
resource "aws_s3_bucket" "prime" {
  bucket = "crdw-prime-${var.environment}"

  tags = {
    Name        = "crdw-prime"
    Environment = var.environment
    Project     = "crdw"
    ManagedBy   = "opentofu"
  }
}

resource "aws_s3_bucket_versioning" "prime" {
  bucket = aws_s3_bucket.prime.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "prime" {
  bucket = aws_s3_bucket.prime.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.redshift.arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "prime" {
  bucket                  = aws_s3_bucket.prime.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "prime" {
  bucket = aws_s3_bucket.prime.id
  policy = data.aws_iam_policy_document.prime_vpc_access.json
}

data "aws_iam_policy_document" "prime_vpc_access" {
  statement {
    sid    = "SecurityGroupAccess"
    effect = "Allow"
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:ListBucket"
    ]
    resources = [
      aws_s3_bucket.prime.arn,
      "${aws_s3_bucket.prime.arn}/*"
    ]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceVpce"
      values   = [aws_vpc_endpoint.s3.id]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceVpc"
      values   = [aws_vpc.main.id]
    }
  }
}

# Redshift needs a buccket for data transfers.
resource "aws_s3_bucket" "redshift" {
  bucket = "crdw-redshift-${var.environment}"

  tags = {
    Name        = "crdw-redshift"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

resource "aws_s3_bucket_versioning" "redshift" {
  bucket = aws_s3_bucket.redshift.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "redshift" {
  bucket = aws_s3_bucket.redshift.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.redshift.arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "redshift" {
  bucket                  = aws_s3_bucket.redshift.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

