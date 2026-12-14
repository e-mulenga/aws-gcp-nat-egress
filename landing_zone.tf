variable "landing_zone_state_bucket" {
  description = "S3 bucket holding the AWS Landing Zone state"
  type        = string
}

variable "landing_zone_state_region" {
  description = "Region of the AWS Landing Zone state bucket"
  type        = string
}

variable "landing_zone_state_key" {
  description = "Object key of the AWS Landing Zone state for this environment"
  type        = string
}

variable "gcp_landing_zone_state_bucket" {
  description = "GCS bucket holding the GCP Landing Zone state"
  type        = string
}

variable "gcp_landing_zone_state_prefix" {
  description = "Prefix of the GCP Landing Zone state for this environment"
  type        = string
}

variable "expected_landing_zone_contract_version" {
  description = "AWS Landing Zone contract_schema_version this repository was written against"
  type        = string
  default     = "3"
}

variable "expected_gcp_landing_zone_schema_version" {
  description = "GCP Landing Zone schema_version this repository was written against"
  type        = string
  default     = "1"
}

module "lz_context" {
  source = "./modules/lz_context"

  aws_state = {
    bucket = var.landing_zone_state_bucket
    key    = var.landing_zone_state_key
    region = var.landing_zone_state_region
  }
  gcp_state = {
    bucket = var.gcp_landing_zone_state_bucket
    prefix = var.gcp_landing_zone_state_prefix
  }
  expected_aws_contract_version = var.expected_landing_zone_contract_version
  expected_gcp_schema_version   = var.expected_gcp_landing_zone_schema_version
  primary_region                = var.primary_region
  dr_region                     = var.dr_region
  gcp_primary_region            = var.gcp_primary_region
  gcp_dr_region                 = var.gcp_dr_region
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  # ---- The one Region per cloud that gets a NAT ----
  aws_region = var.aws_nat_placement == "dr" ? var.dr_region : var.primary_region
  gcp_region = var.gcp_nat_placement == "dr" ? var.gcp_dr_region : var.gcp_primary_region

  # ---- AWS Landing Zone ----
  aws_net          = module.lz_context.aws.networking[local.aws_region]
  alert_topic_arn  = try(module.lz_context.aws.shared_services.monitoring.topic_arn, null)
  aws_lz_has_nat   = length(try(local.aws_net.nat_public_ips, [])) > 0
  public_subnet_id = try(local.aws_net.public_subnet_ids[var.nat_public_subnet_index], null)

  # ---- GCP Landing Zone ----
  gcp_project_id  = module.lz_context.gcp.landing_zone.project_id
  gcp_lz_has_nat  = try(module.lz_context.gcp.networking.nat_name, null) != null
  gcp_ops_channel = try(module.lz_context.gcp.monitoring.notification_channels["ops"], null)
  gcp_nat_subnets = { for k, s in module.lz_context.gcp.networking.subnets : k => s if s.tier == "private" && s.region == local.gcp_region }

  tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
    CostCenter  = var.cost_center
    ManagedBy   = "terraform"
  }
}

# Plan-time checks that need both the Landing Zone outputs and the inputs
resource "terraform_data" "landing_zone_fit" {
  lifecycle {
    precondition {
      condition     = !var.deploy_aws_nat || !local.aws_lz_has_nat
      error_message = "The AWS Landing Zone already exports a NAT gateway for ${local.aws_region} (nat_public_ips is not empty). Set deploy_aws_nat = false: the Landing Zone owns it."
    }
    precondition {
      condition     = !var.deploy_gcp_nat || !local.gcp_lz_has_nat
      error_message = "The GCP Landing Zone already exports a Cloud NAT (networking.nat_name). Set deploy_gcp_nat = false: the Landing Zone owns it."
    }
    precondition {
      condition     = !var.deploy_aws_nat || local.public_subnet_id != null
      error_message = "nat_public_subnet_index ${var.nat_public_subnet_index} is out of range: the Landing Zone exports ${length(local.aws_net.public_subnet_ids)} public subnet(s) in ${local.aws_region}."
    }
    precondition {
      condition     = !var.deploy_gcp_nat || length(local.gcp_nat_subnets) == 1
      error_message = "Expected exactly one private Landing Zone subnet in ${local.gcp_region}, found ${length(local.gcp_nat_subnets)}. Cloud NAT is attached to that one subnet only."
    }
    precondition {
      condition     = !var.enable_aws_nat64_route || var.enable_aws_ipv6_egress
      error_message = "enable_aws_nat64_route needs enable_aws_ipv6_egress = true (NAT64 is for IPv6-only workloads)."
    }
    precondition {
      condition     = var.gcp_nat_min_ports_per_vm <= var.gcp_nat_max_ports_per_vm
      error_message = "gcp_nat_min_ports_per_vm must not exceed gcp_nat_max_ports_per_vm."
    }
  }
}
