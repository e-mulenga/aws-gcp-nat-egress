output "aws" {
  description = "AWS Landing Zone Outputs object"
  value       = local.aws

  depends_on = [terraform_data.contract]
}

output "gcp" {
  description = "GCP Landing Zone Outputs object"
  value       = local.gcp

  depends_on = [terraform_data.contract]
}
