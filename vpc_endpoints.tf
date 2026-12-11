data "aws_vpc_endpoint_service" "s3" {
  service      = "s3"
  service_type = "Gateway"
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id = aws_security_group.ivory_sg.vpc_id
  service_name = data.aws_vpc_endpoint_service.s3.service_name
  vpc_endpoint_type = "Gateway"
  route_table_ids = [aws_route_table.ivory.id]  # critical — without this, traffic bypasses the endpoint

  policy = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Principal": "*",
        "Action": "*",
        "Resource": "*"
      }
    ]
  })

  tags = {
    Name        = "s3-vpc-endpoint"
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "opentofu"
  }
}

