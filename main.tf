locals {
  common_tags = {
    Project     = var.my_website_domain_s3
    Environment = var.environment
    ManagedBy   = "Terraform"
  }

  resource_tags = var.enable_resource_tags ? local.common_tags : null
}

resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

locals {
  effective_bucket_name = var.bucket_name != "" ? var.bucket_name : "${var.my_website_domain_s3}-${var.environment}-${random_string.bucket_suffix.result}"
}

resource "aws_s3_bucket" "site" {
  bucket = local.effective_bucket_name

  tags = local.resource_tags
}

resource "aws_s3_bucket_website_configuration" "site" {
  bucket = aws_s3_bucket.site.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "public_read" {
  bucket = aws_s3_bucket.site.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowPublicRead"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.site.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.site]
}

resource "aws_api_gateway_rest_api" "site_api" {
  name        = "${var.my_website_domain_s3}-${var.environment}-api"
  description = "Public API for static site"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = local.resource_tags
}

resource "aws_api_gateway_resource" "mock" {
  rest_api_id = aws_api_gateway_rest_api.site_api.id
  parent_id   = aws_api_gateway_rest_api.site_api.root_resource_id
  path_part   = "mock"
}

resource "aws_api_gateway_method" "get_mock" {
  rest_api_id   = aws_api_gateway_rest_api.site_api.id
  resource_id   = aws_api_gateway_resource.mock.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "get_mock" {
  rest_api_id = aws_api_gateway_rest_api.site_api.id
  resource_id = aws_api_gateway_resource.mock.id
  http_method = aws_api_gateway_method.get_mock.http_method
  type        = "MOCK"

  request_templates = {
    "application/json" = jsonencode({
      statusCode = 200
    })
  }
}

resource "aws_api_gateway_method_response" "get_mock_200" {
  rest_api_id = aws_api_gateway_rest_api.site_api.id
  resource_id = aws_api_gateway_resource.mock.id
  http_method = aws_api_gateway_method.get_mock.http_method
  status_code = "200"

  response_models = {
    "application/json" = "Empty"
  }

  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin"  = true
    "method.response.header.Access-Control-Allow-Methods" = true
    "method.response.header.Access-Control-Allow-Headers" = true
  }
}

resource "aws_api_gateway_integration_response" "get_mock_200" {
  rest_api_id = aws_api_gateway_rest_api.site_api.id
  resource_id = aws_api_gateway_resource.mock.id
  http_method = aws_api_gateway_method.get_mock.http_method
  status_code = aws_api_gateway_method_response.get_mock_200.status_code

  response_templates = {
    "application/json" = jsonencode({
      message   = "Hola desde API Gateway (MOCK GET)!"
      timestamp = "$context.requestTime"
      status    = "ok"
    })
  }

  response_parameters = {
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
    "method.response.header.Access-Control-Allow-Methods" = "'GET,OPTIONS'"
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type,Authorization'"
  }
}

resource "aws_api_gateway_deployment" "site_api" {
  rest_api_id = aws_api_gateway_rest_api.site_api.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.mock.id,
      aws_api_gateway_method.get_mock.id,
      aws_api_gateway_integration.get_mock.id,
      aws_api_gateway_method_response.get_mock_200.id,
      aws_api_gateway_integration_response.get_mock_200.id
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_iam_role" "apigw_cloudwatch" {
  count = var.enable_apigw_cloudwatch_logs && var.existing_apigw_cloudwatch_role_arn == "" ? 1 : 0

  name = "${var.my_website_domain_s3}-${var.environment}-apigw-cw-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "apigateway.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = local.resource_tags
}

resource "aws_iam_role_policy_attachment" "apigw_cloudwatch" {
  count = var.enable_apigw_cloudwatch_logs && var.existing_apigw_cloudwatch_role_arn == "" ? 1 : 0

  role       = aws_iam_role.apigw_cloudwatch[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonAPIGatewayPushToCloudWatchLogs"
}

resource "aws_api_gateway_account" "this" {
  count = var.enable_apigw_cloudwatch_logs ? 1 : 0

  cloudwatch_role_arn = var.existing_apigw_cloudwatch_role_arn != "" ? var.existing_apigw_cloudwatch_role_arn : aws_iam_role.apigw_cloudwatch[0].arn

  depends_on = [aws_iam_role_policy_attachment.apigw_cloudwatch]
}

resource "aws_cloudwatch_log_group" "api_access" {
  count = var.enable_apigw_cloudwatch_logs ? 1 : 0

  name              = "/aws/apigateway/${var.my_website_domain_s3}-${var.environment}"
  retention_in_days = 14

  tags = local.resource_tags
}

resource "aws_api_gateway_stage" "prod" {
  rest_api_id   = aws_api_gateway_rest_api.site_api.id
  deployment_id = aws_api_gateway_deployment.site_api.id
  stage_name    = "prod"

  dynamic "access_log_settings" {
    for_each = var.enable_apigw_cloudwatch_logs ? [1] : []

    content {
      destination_arn = aws_cloudwatch_log_group.api_access[0].arn
      format = jsonencode({
        requestId      = "$context.requestId"
        ip             = "$context.identity.sourceIp"
        requestTime    = "$context.requestTime"
        httpMethod     = "$context.httpMethod"
        resourcePath   = "$context.resourcePath"
        status         = "$context.status"
        responseLength = "$context.responseLength"
      })
    }
  }

  tags = local.resource_tags

  depends_on = [aws_api_gateway_account.this]
}

locals {
  api_mock_url = "${aws_api_gateway_stage.prod.invoke_url}${aws_api_gateway_resource.mock.path}"
}

resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.site.id
  key          = "index.html"
  content_type = "text/html; charset=utf-8"

  content = templatefile("${path.module}/web/index.html.tftpl", {
    api_url = local.api_mock_url
  })

  etag = md5(templatefile("${path.module}/web/index.html.tftpl", {
    api_url = local.api_mock_url
  }))
}
