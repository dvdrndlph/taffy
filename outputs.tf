output "ivory_ami_id" {
  description = "Resolved AMI ID used for the ivory EC2 instance"
  value       = data.aws_ami.ivory.id
}

output "prime_s3_bucket" {
  value = aws_s3_bucket.prime.bucket
}

output "prime_s3_role_arn" {
  value = aws_iam_role.prime_s3.arn
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "ivory_subnet_id" {
  description = "Ivory EC2 subnet ID"
  value       = aws_subnet.ivory.id
}

output "redshift_primary_subnet_id" {
  description = "Redshift primary subnet ID"
  value       = aws_subnet.redshift_primary.id
}

output "redshift_secondary_subnet_id" {
  description = "Redshift secondary subnet ID"
  value       = aws_subnet.redshift_secondary.id
}

output "ivory_instance_id" {
  description = "Ivory EC2 instance ID"
  value       = aws_instance.ivory.id
}

output "ivory_public_ip" {
  description = "Ivory EC2 public IP"
  value       = aws_instance.ivory.public_ip
}

output "ivory_private_key" {
  value     = tls_private_key.ivory.private_key_pem
  sensitive = true
}

output "ivory_public_key" {
  value     = tls_private_key.ivory.public_key_openssh
  sensitive = true
}

output "cluster_endpoint" {
  description = "Redshift cluster endpoint"
  value       = aws_redshift_cluster.main.endpoint
}

output "cluster_port" {
  description = "Redshift cluster port"
  value       = aws_redshift_cluster.main.port
}

output "database_name" {
  description = "Redshift database name"
  value       = aws_redshift_cluster.main.database_name
}

output "master_username" {
  description = "Redshift master username"
  value       = aws_redshift_cluster.main.master_username
}

output "master_password" {
  description = "Redshift master password"
  value       = var.redshift_password
  sensitive   = true
}

output "cluster_identifier" {
  description = "Redshift cluster identifier"
  value       = aws_redshift_cluster.main.cluster_identifier
}

output "jdbc_url" {
  description = "JDBC connection URL"
  value       = "jdbc:redshift://${aws_redshift_cluster.main.endpoint}/${aws_redshift_cluster.main.database_name}"
}

output "connection_string" {
  description = "psql-compatible connection string"
  value       = "psql -h ${aws_redshift_cluster.main.endpoint} -p ${aws_redshift_cluster.main.port} -U ${aws_redshift_cluster.main.master_username} -d ${aws_redshift_cluster.main.database_name}"
}

