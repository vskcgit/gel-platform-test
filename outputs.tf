output "bucket_a_name" {
  description = "Name of the raw-upload S3 bucket (Bucket A)."
  value       = aws_s3_bucket.bucket_a.id
}

output "bucket_b_name" {
  description = "Name of the clean-image S3 bucket (Bucket B)."
  value       = aws_s3_bucket.bucket_b.id
}

output "lambda_function_name" {
  description = "Name of the EXIF-stripping Lambda function."
  value       = aws_lambda_function.exif_stripper.function_name
}

output "user_a_access_key_id" {
  description = "AWS Access Key ID for User A."
  value       = aws_iam_access_key.user_a.id
}

output "user_a_secret_access_key" {
  description = "AWS Secret Access Key for User A."
  value       = aws_iam_access_key.user_a.secret
  sensitive   = true
}

output "user_b_access_key_id" {
  description = "AWS Access Key ID for User B."
  value       = aws_iam_access_key.user_b.id
}

output "user_b_secret_access_key" {
  description = "AWS Secret Access Key for User B."
  value       = aws_iam_access_key.user_b.secret
  sensitive   = true
}
