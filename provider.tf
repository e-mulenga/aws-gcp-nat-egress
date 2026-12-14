terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.27.0, < 7.0"
    }
    google = {
      source  = "hashicorp/google"
      version = ">= 6.40, < 8.13"
    }
  }

  # Partial backend: bucket, region, encrypt and use_lockfile come from environments/<env>/backend.hcl,
  # the key is passed by scripts/tf.sh (aws-gcp-nat-egress/<env>.tfstate): one state, and so one NAT per cloud, per environment.
  backend "s3" {}
}

# AWS: the single Region where the NAT gateway lives (primary by default, DR only when aws_nat_placement = "dr").
provider "aws" {
  region = local.aws_region

  default_tags {
    tags = local.tags
  }
}

# GCP: the single region where the Cloud Router and Cloud NAT live. The project comes from the GCP Landing Zone remote state.
# Local runs impersonate the Landing Zone Terraform service account; CI uses Workload Identity Federation.
provider "google" {
  region                      = local.gcp_region
  impersonate_service_account = var.gcp_impersonate_service_account
}
