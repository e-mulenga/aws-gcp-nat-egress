# One object, same shape as the Landing Zones' "Outputs", so other stacks can read it from remote state.
output "Outputs" {
  description = "NAT egress contract (schema 1): what was deployed per cloud"
  value = {
    contract_schema_version = "1"
    environment             = var.environment
    aws = {
      deployed               = var.deploy_aws_nat
      region                 = local.aws_region
      placement              = var.aws_nat_placement
      nat_gateway_id         = try(module.aws_nat[0].nat_gateway_id, null)
      nat_public_ip          = try(module.aws_nat[0].nat_public_ip, null)
      nat_subnet_id          = try(module.aws_nat[0].nat_subnet_id, null)
      availability_zone      = try(module.aws_nat[0].nat_availability_zone, null)
      route_table_ids        = try(module.aws_nat[0].route_table_ids, [])
      subnets_gaining_egress = try(module.aws_nat[0].subnets_gaining_egress, [])
      database_subnets_gain  = try(module.aws_nat[0].database_subnets_gain_egress, null)
      ipv6                   = try(module.aws_nat[0].ipv6, null)
      alarm_created          = try(module.aws_nat[0].alarm_created, false)
    }
    gcp = {
      deployed      = var.deploy_gcp_nat
      region        = local.gcp_region
      placement     = var.gcp_nat_placement
      router_name   = try(module.gcp_nat[0].router_name, null)
      nat_name      = try(module.gcp_nat[0].nat_name, null)
      served_subnet = try(module.gcp_nat[0].served_subnet, null)
      nat_ip        = try(module.gcp_nat[0].nat_ip, null)
      ipv6          = try(module.gcp_nat[0].ipv6, null)
      alert_created = try(module.gcp_nat[0].alert_created, false)
    }
  }
}

output "required_landing_zone_permissions" {
  description = "Permissions the deploying identities need (nothing else is created in the Landing Zones)"
  value = {
    aws = [
      "ec2:CreateNatGateway", "ec2:DeleteNatGateway", "ec2:DescribeNatGateways",
      "ec2:AllocateAddress", "ec2:ReleaseAddress", "ec2:DescribeAddresses",
      "ec2:CreateRoute", "ec2:DeleteRoute", "ec2:DescribeRouteTables", "ec2:DescribeSubnets", "ec2:DescribeVpcs",
      "ec2:CreateEgressOnlyInternetGateway", "ec2:DeleteEgressOnlyInternetGateway", "ec2:DescribeEgressOnlyInternetGateways",
      "ec2:CreateTags", "ec2:DeleteTags",
      "cloudwatch:PutMetricAlarm", "cloudwatch:DeleteAlarms", "cloudwatch:DescribeAlarms",
    ]
    gcp = ["roles/compute.networkAdmin (Cloud Router, Cloud NAT, addresses)", "roles/monitoring.alertPolicyEditor"]
  }
}
