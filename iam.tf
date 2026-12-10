resource "aws_iam_role" "redshift_s3" {
  name = "redshift-s3-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "redshift.amazonaws.com" }
    }]
  })

  tags = {
    Environment = var.environment
    Project     = "crdw"
    ManagedBy   = "opentofu"
  }
}

resource "aws_iam_role_policy" "redshift_s3" {
  name = "redshift-s3-policy"
  role = aws_iam_role.redshift_s3.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.redshift.arn,
          "${aws_s3_bucket.redshift.arn}/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt", "kms:GenerateDataKey"]
        Resource = aws_kms_key.redshift.arn
      }
    ]
  })
}

# --- Prime S3 Role ---
resource "aws_iam_role" "prime_s3" {
  name = "prime-s3-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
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
  role = aws_iam_role.prime_s3.id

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
        "${aws_s3_bucket.prime.arn}/*"
      ]
    }]
  })
}

resource "aws_iam_instance_profile" "prime_s3" {
  name = "prime-s3-profile"
  role = aws_iam_role.prime_s3.name

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

