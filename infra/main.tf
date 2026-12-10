# Automatically look up the latest official Ubuntu 22.04 AMI in your region
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# 1. S3 Bucket for storing your HLS .m3u8 and .ts streaming files
resource "aws_s3_bucket" "media" {
  bucket = var.media_bucket_name

  tags = {
    Name    = "hls-media-bucket"
    Project = "hls-cdn-project"
  }
}

resource "aws_s3_bucket_public_access_block" "media" {
  bucket = aws_s3_bucket.media.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 2. Security Group (Firewall rules for Edge nodes)
resource "aws_security_group" "edge_sg" {
  name        = "hls-edge-sg"
  description = "Allow SSH, HTTP, and HTTPS traffic"

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.125.130.106/32"] # Tip: replace with YOUR_PUBLIC_IP/32 for tighter security
  }

  dynamic "ingress" {
    for_each = [8081]
    content {
      description = "Public edge port ${ingress.value}"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "hls-edge-sg"
    Project = "hls-cdn-project"
  }
}

# 3. Security Group (Firewall rules for Origin node)
resource "aws_security_group" "origin_sg" {
  name        = "hls-origin-sg"
  description = "Allow SSH on 22 and restrict origin port 8080 to edge_sg only"

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.125.130.106/32"] # Tip: replace with YOUR_PUBLIC_IP/32 for tighter security
  }

  dynamic "ingress" {
    for_each = [8080]
    content {
      description     = "Allow origin port ${ingress.value} from edge security group only"
      from_port       = ingress.value
      to_port         = ingress.value
      protocol        = "tcp"
      security_groups = [aws_security_group.edge_sg.id]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "hls-origin-sg"
    Project = "hls-cdn-project"
  }
}

# Bootstrap script that runs automatically when each EC2 instance boots
locals {
  bootstrap_script = <<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y docker.io docker-compose-v2 awscli git
    systemctl enable docker
    systemctl start docker
    usermod -aG docker ubuntu
    mkdir -p /home/ubuntu/hls-cdn-project/origin/html
    chown -R ubuntu:ubuntu /home/ubuntu/hls-cdn-project/origin/html
  EOF
}

# 3. Origin EC2 Server (1 node)
resource "aws_instance" "origin" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.ssh_key_name
  vpc_security_group_ids = [aws_security_group.origin_sg.id]
  user_data              = local.bootstrap_script

  tags = {
    Name    = "hls-origin-server"
    Role    = "origin"
    Project = "hls-cdn-project"
  }
}

# 4. Edge EC2 Servers (2 nodes via count)
resource "aws_instance" "edge" {
  count                  = var.edge_count
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.ssh_key_name
  vpc_security_group_ids = [aws_security_group.edge_sg.id]
  user_data              = local.bootstrap_script

  tags = {
    Name    = "hls-edge-server-${count.index + 1}"
    Role    = "edge"
    Project = "hls-cdn-project"
  }
}