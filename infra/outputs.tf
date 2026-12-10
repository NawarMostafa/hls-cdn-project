output "media_bucket_name" {
  description = "S3 bucket name storing HLS media assets"
  value       = aws_s3_bucket.media.bucket
}

output "origin_public_ip" {
  description = "Public IP address of the origin EC2 instance"
  value       = aws_instance.origin.public_ip
}

output "origin_private_ip" {
  description = "Private VPC IP address of the origin EC2 instance"
  value       = aws_instance.origin.private_ip
}

output "edge_public_ips" {
  description = "Public IP addresses of the edge EC2 instances"
  value       = [for inst in aws_instance.edge : inst.public_ip]
}

output "edge_private_ips" {
  description = "Private VPC IP addresses of the edge EC2 instances"
  value       = [for inst in aws_instance.edge : inst.private_ip]
}