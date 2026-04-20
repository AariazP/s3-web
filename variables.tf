variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "us-east-1"
}

variable "my_website_domain_s3" {
  description = "Project name used for resource naming"
  type        = string
  default     = "public-static-site"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,30}$", var.my_website_domain_s3))
    error_message = "my_website_domain_s3 must use lowercase letters, numbers, and hyphens (3-30 chars)."
  }
}

variable "environment" {
  description = "Environment tag"
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^[a-z0-9-]{2,15}$", var.environment))
    error_message = "environment must use lowercase letters, numbers, and hyphens (2-15 chars)."
  }
}

variable "bucket_name" {
  description = "Optional globally unique S3 bucket name. If empty, Terraform generates one."
  type        = string
  default     = ""

  validation {
    condition = (
      var.bucket_name == "" ||
      (
        length(var.bucket_name) >= 3 &&
        length(var.bucket_name) <= 63 &&
        can(regex("^[a-z0-9][a-z0-9.-]*[a-z0-9]$", var.bucket_name))
      )
    )
    error_message = "bucket_name must be empty or a valid S3 bucket name (3-63 chars, lowercase letters, numbers, dots, hyphens)."
  }
}

variable "enable_resource_tags" {
  description = "Enable AWS resource tags. Disable if IAM principal cannot tag resources."
  type        = bool
  default     = false
}

variable "enable_apigw_cloudwatch_logs" {
  description = "Enable API Gateway account logging integration (requires IAM and CloudWatch Logs permissions)."
  type        = bool
  default     = false
}

variable "existing_apigw_cloudwatch_role_arn" {
  description = "Existing IAM role ARN for API Gateway CloudWatch logs. Used when logging is enabled and role creation is not allowed."
  type        = string
  default     = ""
}
