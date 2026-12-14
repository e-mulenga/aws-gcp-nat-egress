variable "aws_state" {
  description = "Location of the AWS Landing Zone Terraform state (S3 backend)"
  type = object({
    bucket = string
    key    = string
    region = string
  })
}

variable "gcp_state" {
  description = "Location of the GCP Landing Zone Terraform state (GCS backend)"
  type = object({
    bucket = string
    prefix = string
  })
}

variable "expected_aws_contract_version" {
  description = "AWS Landing Zone contract_schema_version the caller was written against"
  type        = string
}

variable "expected_gcp_schema_version" {
  description = "GCP Landing Zone schema_version the caller was written against"
  type        = string
}

variable "primary_region" {
  description = "Approved AWS primary Region"
  type        = string
}

variable "dr_region" {
  description = "Approved AWS DR Region"
  type        = string
}

variable "gcp_primary_region" {
  description = "Approved GCP primary region"
  type        = string
}

variable "gcp_dr_region" {
  description = "Approved GCP DR region"
  type        = string
}
