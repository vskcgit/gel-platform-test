#  User A – Read/Write to Bucket A 

resource "aws_iam_user" "user_a" {
  name = "${var.project_prefix}-user-a"
}

data "aws_iam_policy_document" "user_a_policy" {
  statement {
    sid = "BucketAObjectAccess"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = ["${aws_s3_bucket.bucket_a.arn}/*"]
  }

  statement {
    sid       = "BucketAListAccess"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.bucket_a.arn]
  }
}

resource "aws_iam_policy" "user_a_policy" {
  name   = "${var.project_prefix}-user-a-policy"
  policy = data.aws_iam_policy_document.user_a_policy.json
}

resource "aws_iam_user_policy_attachment" "user_a" {
  user       = aws_iam_user.user_a.name
  policy_arn = aws_iam_policy.user_a_policy.arn
}

resource "aws_iam_access_key" "user_a" {
  user = aws_iam_user.user_a.name
}

# User B – Read from Bucket B 

resource "aws_iam_user" "user_b" {
  name = "${var.project_prefix}-user-b"
}

data "aws_iam_policy_document" "user_b_policy" {
  statement {
    sid       = "BucketBObjectRead"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.bucket_b.arn}/*"]
  }

  statement {
    sid       = "BucketBListAccess"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.bucket_b.arn]
  }
}

resource "aws_iam_policy" "user_b_policy" {
  name   = "${var.project_prefix}-user-b-policy"
  policy = data.aws_iam_policy_document.user_b_policy.json
}

resource "aws_iam_user_policy_attachment" "user_b" {
  user       = aws_iam_user.user_b.name
  policy_arn = aws_iam_policy.user_b_policy.arn
}

resource "aws_iam_access_key" "user_b" {
  user = aws_iam_user.user_b.name
}
