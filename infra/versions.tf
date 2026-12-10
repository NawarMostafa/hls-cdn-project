terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket       = "naw-tfstate-hls-cdn" # Must match the S3 bucket you created in Step 4
    key          = "hls-cdn/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true # Native S3 state locking (.tflock) — no DynamoDB table needed
  }
}

provider "aws" {
  region = var.aws_region
}