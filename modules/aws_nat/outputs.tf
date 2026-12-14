output "nat_gateway_id" {
  description = "NAT gateway id"
  value       = aws_nat_gateway.this.id
}

output "nat_public_ip" {
  description = "Elastic IP of the NAT gateway (the address the internet sees; it changes if the gateway is destroyed and created again)"
  value       = aws_eip.nat.public_ip
}

output "nat_subnet_id" {
  description = "Public subnet that hosts the NAT gateway"
  value       = var.public_subnet_id
}

output "nat_availability_zone" {
  description = "Availability Zone of the NAT gateway"
  value       = data.aws_subnet.nat.availability_zone
}

output "route_table_ids" {
  description = "Route tables that received the default routes"
  value       = sort(tolist(local.target_rtbs))
}

output "subnets_gaining_egress" {
  description = "Subnets associated with those route tables, read from AWS"
  value       = sort(tolist(local.gaining))
}

output "database_subnets_gain_egress" {
  description = "True when database subnets share a target route table (they get egress too); to avoid it the Landing Zone needs separate database route tables"
  value       = local.database_subnets_gain_egress
}

output "ipv6" {
  description = "IPv6 egress status"
  value = {
    requested           = var.enable_ipv6
    vpc_has_ipv6        = local.vpc_has_ipv6
    active              = local.ipv6_active
    egress_only_gateway = try(aws_egress_only_internet_gateway.this[0].id, null)
    nat64_route_enabled = var.enable_nat64_route && local.ipv6_active
    note                = local.ipv6_active ? "IPv6 egress goes through the egress-only internet gateway (no inbound connections)" : (var.enable_ipv6 ? "Skipped: the Landing Zone VPC has no IPv6 CIDR" : "Disabled by enable_aws_ipv6_egress")
  }
}

output "alarm_created" {
  description = "Whether the port-allocation alarm was created (needs the Landing Zone topic in the same Region)"
  value       = length(aws_cloudwatch_metric_alarm.port_allocation) > 0
}
