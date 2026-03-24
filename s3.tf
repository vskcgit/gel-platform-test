#  Bucket A – raw uploads 

resource "aws_s3_bucket" "bucket_a" {
  bucket = "${var.project_prefix}-bucket-a"
}

resource "aws_s3_bucket_versioning" "bucket_a" {
  bucket = aws_s3_bucket.bucket_a.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "bucket_a" {
  bucket = aws_s3_bucket.bucket_a.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "bucket_a" {
  bucket                  = aws_s3_bucket.bucket_a.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Allow S3 to invoke Lambda when a new object is created in Bucket A
resource "aws_s3_bucket_notification" "bucket_a_trigger" {
  bucket = aws_s3_bucket.bucket_a.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.exif_stripper.arn
    events              = ["s3:ObjectCreated:*"]
    filter_suffix       = ".jpg"
  }

  depends_on = [aws_lambda_permission.allow_s3]
}

#  Bucket B – clean images 

resource "aws_s3_bucket" "bucket_b" {
  bucket = "${var.project_prefix}-bucket-b"
}

resource "aws_s3_bucket_versioning" "bucket_b" {
  bucket = aws_s3_bucket.bucket_b.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "bucket_b" {
  bucket = aws_s3_bucket.bucket_b.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "bucket_b" {
  bucket                  = aws_s3_bucket.bucket_b.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
