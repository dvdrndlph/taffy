resource "aws_iam_role" "db" {
  name = "db-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "redshift.amazonaws.com" }
    }, {
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

resource "aws_iam_role_policy" "prime_s3" {
  name = "prime-s3-policy"
  role = aws_iam_role.db.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "kms:Decrypt",
        "kms:GenerateDataKey",
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ]
      Resource = [
        aws_s3_bucket.prime.arn,
        "${aws_s3_bucket.prime.arn}/*",
      ]
    }]
  })
}

# data "aws_kms_key" "redshift" {
  # key_id = "alias/redshift-crdw"  # use your alias if one exists
# }

resource "aws_kms_key" "redshift" {
  description         = "Redshift encryption key"
  key_id = "alias/redshift-crdw" 
  enable_key_rotation = true
}

resource "aws_kms_alias" "redshift" {
  name          = "alias/redshift-crdw"
  target_key_id = aws_kms_key.redshift.key_id
}

resource "aws_s3_bucket_public_access_block" "redshift" {
  bucket                  = aws_s3_bucket.redshift.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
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

resource "aws_iam_role_policy" "redshift_s3" {
  name = "redshift-s3-policy"
  role = aws_iam_role.db.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Sid =  "S3Access"
      Action = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ]
      Resource = [
        data.aws_s3_bucket.redshift.arn,
        "${data.aws_s3_bucket.redshift.arn}/*"
      ]
    },
    {
      Sid = "KMSAccess"
      Effect = "Allow"
      Action = [
        "kms:Decrypt",
        "kms:GenerateDataKey"
      ]
      Resource = [data.aws_kms_key.redshift.arn]
    }]
  })
}

# There can be only one INSTANCE profile, so it must entail settings for both
# the prime and redshift S3 bucket actions. Profiles, roles, and policies,
# how do they interact? A policy describes what actions can (or can't) be performed
# on which resources (services). A given policy is tied to a particular role.
# This is counterintuitive, but all roles are scoped to who (or what services)
# can adopt the rule. Associaated policies (there may be more than one)
# control what the associated role is actually allowed to do with specific resources. 
resource "aws_iam_instance_profile" "db" {
  name = "db-profile"
  role = aws_iam_role.db.name

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

