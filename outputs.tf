output "s3_bucket_name" {
  description = "S3 bucket that hosts the static website"
  value       = aws_s3_bucket.site.bucket
}

output "website_url" {
  description = "Public static website URL"
  value       = "http://${aws_s3_bucket.site.bucket}.s3-website-${var.aws_region}.amazonaws.com"
}

output "api_mock_url" {
  description = "Public API Gateway mock GET endpoint"
  value       = local.api_mock_url
}

output "apigw_cloudwatch_role_arn" {
  description = "IAM role used by API Gateway for CloudWatch logs"
  value       = var.enable_apigw_cloudwatch_logs ? (var.existing_apigw_cloudwatch_role_arn != "" ? var.existing_apigw_cloudwatch_role_arn : aws_iam_role.apigw_cloudwatch[0].arn) : null
}
