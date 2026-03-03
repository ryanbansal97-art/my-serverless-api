
terraform {
  backend "s3" {
    bucket = "your-unique-bucket-name" # You must create this bucket in S3 first!
    key    = "state/terraform.tfstate"
    region = "eu-north-1"
  }
}






provider "aws" {
  region = "eu-north-1" # Keeping your current region
}

# 1. Package the code automatically
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "lambda.js"
  output_path = "lambda_function.zip"
}

# 2. Create IAM Role for Lambda
resource "aws_iam_role" "lambda_exec" {
  name = "serverless_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# 3. Create the Lambda Function
resource "aws_lambda_function" "hello_world" {
  filename         = "lambda_function.zip"
  function_name    = "TerraformLambdaFunction"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "lambda.handler" # Matches filename.exportName
  runtime          = "nodejs20.x"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
}

# 4. Create the HTTP API Gateway (V2)
resource "aws_apigatewayv2_api" "lambda_api" {
  name          = "TerraformServerlessAPI"
  protocol_type = "HTTP"
}

# 5. Create a Route (/serverlessresponse)
resource "aws_apigatewayv2_route" "hello_route" {
  api_id    = aws_apigatewayv2_api.lambda_api.id
  route_key = "GET /hello"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# 6. Integration: Connect API to Lambda
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id           = aws_apigatewayv2_api.lambda_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.hello_world.invoke_arn
}

# 7. Permission for API Gateway to call Lambda
resource "aws_lambda_permission" "api_gw" {
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.hello_world.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.lambda_api.execution_arn}/*/*"
}

# Output the URL so you don't have to look for it
output "base_url" {
  value = "${aws_apigatewayv2_api.lambda_api.api_endpoint}/hello"
}
