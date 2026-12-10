variable "aws_region" {
  description = "AWS region to deploy the streaming infrastructure"
  type        = string
  default     = "eu-north-1"
}

variable "instance_type" {
  description = "EC2 instance size for origin and edge nodes (t3.micro is Free Tier eligible in eu-north-1)"
  type        = string
  default     = "t3.micro"
}

variable "edge_count" {
  description = "Number of edge Nginx nodes to provision"
  type        = number
  default     = 2
}

variable "media_bucket_name" {
  description = "Globally unique S3 bucket name for HLS video files"
  type        = string
  default     = "naw-hls-media-assets-2026"
}

variable "ssh_key_name" {
  description = "Name of your existing EC2 Key Pair in AWS for Termius SSH access"
  type        = string
}