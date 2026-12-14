# Read-only view of both Landing Zones. Creates nothing.
# Both Landing Zones publish one object named "Outputs"; the sections used here are:
#   AWS Landing Zone: networking[<Region>] (vpc_id, subnets, route tables, nat_public_ips), regions, shared_services.monitoring
#   GCP Landing Zone: networking (vpc_self_link, subnets, nat_name), landing_zone (project_id, regions), monitoring

data "terraform_remote_state" "aws_lz" {
  backend = "s3"

  config = {
    bucket  = var.aws_state.bucket
    key     = var.aws_state.key
    region  = var.aws_state.region
    encrypt = true
  }
}

data "terraform_remote_state" "gcp_lz" {
  backend = "gcs"

  config = {
    bucket = var.gcp_state.bucket
    prefix = var.gcp_state.prefix
  }
}

locals {
  aws = data.terraform_remote_state.aws_lz.outputs.Outputs
  gcp = data.terraform_remote_state.gcp_lz.outputs.Outputs
}

resource "terraform_data" "contract" {
  lifecycle {
    precondition {
      condition     = local.aws.landing_zone.contract_schema_version == var.expected_aws_contract_version
      error_message = "AWS Landing Zone contract_schema_version is '${local.aws.landing_zone.contract_schema_version}', expected '${var.expected_aws_contract_version}'."
    }
    precondition {
      condition     = local.aws.regions.primary == var.primary_region && local.aws.regions.dr == var.dr_region
      error_message = "AWS Landing Zone regions (primary/dr) do not match the approved af-south-1 / eu-west-1."
    }
    precondition {
      condition = alltrue([
        for r in [var.primary_region, var.dr_region] :
        contains(keys(local.aws.networking), r)
        && try(local.aws.networking[r].vpc_id, "") != ""
        && length(try(local.aws.networking[r].public_subnet_ids, [])) >= 1
        && length(try(local.aws.networking[r].public_route_table_ids, [])) >= 1
        && length(try(local.aws.networking[r].private_subnet_ids, [])) >= 1
        && length(try(local.aws.networking[r].private_route_table_ids, [])) >= 1
      ])
      error_message = "The AWS Landing Zone must export networking[<Region>] with vpc_id, public and private subnet and route table ids for both the primary and the DR Region."
    }
    precondition {
      condition     = local.gcp.landing_zone.schema_version == var.expected_gcp_schema_version
      error_message = "GCP Landing Zone schema_version is '${local.gcp.landing_zone.schema_version}', expected '${var.expected_gcp_schema_version}'."
    }
    precondition {
      condition     = local.gcp.landing_zone.regions.primary == var.gcp_primary_region && local.gcp.landing_zone.regions.dr == var.gcp_dr_region
      error_message = "GCP Landing Zone regions (primary/dr) do not match the approved africa-south1 / europe-west1."
    }
    precondition {
      condition     = try(local.gcp.landing_zone.project_id, "") != ""
      error_message = "The GCP Landing Zone must export landing_zone.project_id."
    }
    precondition {
      condition     = try(local.gcp.networking.vpc_self_link, "") != "" && length(try(local.gcp.networking.subnets, {})) > 0
      error_message = "The GCP Landing Zone must export networking.vpc_self_link and networking.subnets."
    }
  }
}
