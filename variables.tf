variable "aws_region" {
  description = "AWS region to deploy resources into."
  type        = string
  default     = "eu-west-1"
}

variable "project_prefix" {
  description = "Short identifier prepended to all resource names."
  type        = string
  default     = "gel-test"
}

variable "pillow_layer_arn" {
  description = <<-EOT
    KLayers ARN for Pillow - region-specific.
    Look up the correct ARN for your region and Python version at:
    https://github.com/keithrozario/Klayers/tree/master/deployments/python3.12
  EOT
  type        = string
}
