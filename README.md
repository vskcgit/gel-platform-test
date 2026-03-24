# AWS/Terraform/Python Exercise

## Overview

This solution automates the removal of EXIF metadata from `.jpg` files uploaded to an S3 bucket, and manages IAM users with scoped access to each bucket.

### Architecture


User uploads .jpg → S3 Bucket A → S3 Event Notification → Lambda Function → strips EXIF → S3 Bucket B


- **S3 Bucket A** – Upload destination for raw `.jpg` files
- **S3 Bucket B** – Stores cleaned `.jpg` files (EXIF-stripped), same path structure as Bucket A
- **Lambda Function** – Triggered by S3 `ObjectCreated` events on Bucket A; uses Pillow to strip EXIF metadata
- **IAM User A** – Read/Write access to Bucket A
- **IAM User B** – Read-only access to Bucket B

## Project Structure


├── terraform/
│   ├── main.tf                    # Provider & Terraform version constraints
│   ├── variables.tf               # Input variables (incl. pillow_layer_arn)
│   ├── outputs.tf                 # Stack outputs
│   ├── s3.tf                      # S3 buckets A and B + event notification
│   ├── iam.tf                     # IAM users, policies, and access keys
│   ├── lambda.tf                  # Lambda function, role, and S3 trigger
│   └── terraform.tfvars.example   # Example variable values
├── lambda/
│   ├── handler.py        # Lambda function source code
│   └── requirements.txt  # Local dev/test dependencies only
├── tests/
│   ├── test_handler.py   # Unit tests for the Lambda handler
│   └── conftest.py       # Pytest fixtures
└── README.md

## How Pillow is Provided

Pillow has compiled C extensions, so it can't simply be zipped up from a Mac or Windows machine — the binaries must match the Lambda Linux environment.

This solution uses the **[KLayers](https://github.com/keithrozario/Klayers) public Lambda layer** — a well-maintained set of pre-built layers for common Python packages. 
Terraform attaches the layer ARN to the Lambda function at deploy time. **No Docker build, no manual `pip install -t`, no packaging step at all.**

The zip deployed to Lambda contains only `handler.py`. Pillow is mounted from the layer automatically when the function runs.

## Prerequisites

| Tool      | Version  |
|-----------|----------|
| Terraform | >= 1.3   |
| Python    | >= 3.12  |
| AWS CLI   | >= 2.x   |


## Deployment

### 1. Configure Terraform variables

Copy the example file and fill in your values:

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

The key value to set is `pillow_layer_arn`. Look up the correct ARN for your region here:
 https://github.com/keithrozario/Klayers/tree/master/deployments/python3.12


# terraform/terraform.tfvars
aws_region       = "eu-west-1"
project_prefix   = "gel-test"
pillow_layer_arn = "arn:aws:lambda:eu-west-1:770693421928:layer:Klayers-p312-Pillow:1"


### 2. Deploy with Terraform

cd terraform
terraform init
terraform plan
terraform apply


### 3. Retrieve IAM credentials from outputs


terraform output -json


> **Security note:** Access keys are stored in Terraform state. 
For production use, consider AWS Secrets Manager or rotating credentials via CI/CD.


## Running Tests

Pillow is installed locally here only for running tests — it is **not** bundled into the Lambda zip.

```bash
pip install -r lambda/requirements.txt
pytest tests/ -v
```

---

## Design Decisions

| Decision | Rationale |
---
**KLayers for Pillow** - Avoids any build step. The layer is pre-compiled for the Lambda Linux environment and maintained publicly. Only the ARN changes per region. 
**Lambda over ECS/EC2** - Event-driven, serverless, zero idle cost; perfectly suited to async file processing. 
**Pillow for EXIF stripping** - Re-saving a JPEG without passing metadata naturally drops all EXIF. Simple and reliable. 
**Same key path preserved** - Lambda copies the S3 object key verbatim to Bucket B, satisfying the path-parity requirement. 
**Least-privilege IAM** - User A: `GetObject`, `PutObject`, `DeleteObject`, `ListBucket` on Bucket A only. User B: `GetObject`, `ListBucket` on Bucket B only. 
**Versioning on both buckets** - Protects against accidental overwrites. 
