# IAM role for Lambda 

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_exec" {
  name               = "${var.project_prefix}-lambda-exec-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

# Allow Lambda to read from Bucket A and write to Bucket B
data "aws_iam_policy_document" "lambda_s3" {
  statement {
    sid     = "ReadBucketA"
    actions = ["s3:GetObject"]
    resources = [
      "${aws_s3_bucket.bucket_a.arn}/*",
    ]
  }

  statement {
    sid     = "WriteBucketB"
    actions = ["s3:PutObject"]
    resources = [
      "${aws_s3_bucket.bucket_b.arn}/*",
    ]
  }
}

resource "aws_iam_role_policy" "lambda_s3" {
  name   = "${var.project_prefix}-lambda-s3-policy"
  role   = aws_iam_role.lambda_exec.id
  policy = data.aws_iam_policy_document.lambda_s3.json
}

# Attach AWS-managed policy for basic Lambda logging
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Lambda deployment package 
# Only package handler.py - Pillow is provided via the KLayers Lambda layer
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/handler.py"
  output_path = "${path.module}/../lambda/function.zip"
}

#  Lambda function 
resource "aws_lambda_function" "exif_stripper" {
  function_name    = "${var.project_prefix}-exif-stripper"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  timeout          = 30   # seconds; increase for very large images
  memory_size      = 256  # MB

  # Pillow is sourced from the KLayers public Lambda layer - no build step needed.
  # Find ARNs at: https://github.com/keithrozario/Klayers/tree/master/deployments/python3.12
  layers = [var.pillow_layer_arn]

  environment {
    variables = {
      DEST_BUCKET = aws_s3_bucket.bucket_b.id
    }
  }
}

# Grant S3 permission to invoke the Lambda
resource "aws_lambda_permission" "allow_s3" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.exif_stripper.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.bucket_a.arn
}
