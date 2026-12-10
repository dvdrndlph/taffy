data "aws_vpc_endpoint_service" "s3" {
  service      = "s3"
  service_type = "Gateway"
}

data "aws_security_group" "ivory" {
  id = var.ivory_security_group_id
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id       = data.aws_security_group.ivory.vpc_id
  service_name = data.aws_vpc_endpoint_service.s3.service_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ]
      Resource = [
        aws_s3_bucket.prime.arn,
        "${aws_s3_bucket.prime.arn}/*"
      ]
      Condition = {
        StringEquals = {
          "aws:SourceVpc" = data.aws_security_group.ivory.vpc_id
        }
      }
    }]
  })

  tags = {
    Name        = "s3-vpc-endpoint"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

