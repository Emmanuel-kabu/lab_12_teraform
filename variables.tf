variable "aws_region" {
  description = "AWS region to deploy the VPC into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used as a prefix for all resource names and tags."
  type        = string
  default     = "data-platform"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.project_name))
    error_message = "project_name must be lowercase, start with a letter, and use only letters, digits, or hyphens."
  }
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "vpc_cidr" {
  description = "Primary CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "public_subnets" {
  description = "Map of public subnets keyed by short name. Each entry needs a CIDR and an availability zone."
  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
  default = {
    "1a" = {
      cidr_block        = "10.0.1.0/24"
      availability_zone = "us-east-1a"
    }
  }
}

variable "private_subnets" {
  description = "Map of private subnets keyed by short name. Tier indicates intended workload (db, compute)."
  type = map(object({
    cidr_block        = string
    availability_zone = string
    tier              = string
  }))
  default = {
    "1a" = {
      cidr_block        = "10.0.2.0/24"
      availability_zone = "us-east-1a"
      tier              = "db"
    }
    "1b" = {
      cidr_block        = "10.0.3.0/24"
      availability_zone = "us-east-1b"
      tier              = "compute"
    }
  }
}

variable "enable_nat_gateway" {
  description = "Whether to create the NAT Gateway and its Elastic IP. Disable in non-active environments to save cost (~$232/month)."
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Enable DNS resolution in the VPC. Required for VPC endpoints to resolve service names."
  type        = bool
  default     = true
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames in the VPC. Required for interface VPC endpoints with private DNS."
  type        = bool
  default     = true
}

variable "additional_tags" {
  description = "Extra tags merged into the default tag set applied to every resource."
  type        = map(string)
  default     = {}
}
