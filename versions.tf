terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
  }

  # For production, configure a remote backend (e.g. S3 + DynamoDB lock table).
  # backend "s3" {
  #   bucket         = "your-tfstate-bucket"
  #   key            = "data-platform/lab-1.2/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
}
