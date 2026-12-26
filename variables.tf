variable "region" {
  type        = string
  description = "AWS region to deploy into"
  default     = "us-east-1"
}

variable "project" {
  type        = string
  description = "Short project name, used to name resources"
  default     = "tf-web"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,15}$", var.project))
    error_message = "project must be 2-16 characters: lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment"
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "owner" {
  type        = string
  description = "Person or team responsible for these resources"
  default     = "yash"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC. Each public subnet gets a range 8 bits smaller."
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrsubnet(var.vpc_cidr, 8, 1))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block with room for /24-sized subnets."
  }
}

variable "instance_type" {
  type        = string
  description = "x86_64 EC2 instance type for the web servers"
  default     = "t3.micro"
}

variable "min_size" {
  type        = number
  description = "Minimum number of web servers"
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "Use at least 2 servers so one Availability Zone can fail."
  }
}

variable "max_size" {
  type        = number
  description = "Maximum number of web servers"
  default     = 4
}

variable "certificate_arn" {
  type        = string
  description = "ACM certificate ARN. When set, HTTPS is served and HTTP redirects to it."
  default     = null
}

variable "alarm_email" {
  type        = string
  description = "Email address for alarm notifications. AWS sends a confirmation link first."
  default     = null
}

variable "enable_private_subnets" {
  type        = bool
  description = "Run web servers in private subnets behind a NAT gateway. Adds hourly and data charges."
  default     = false
}
