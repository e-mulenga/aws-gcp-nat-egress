# One zonal NAT gateway (with one Elastic IP) in one Landing Zone public subnet, plus the default routes
# in the Landing Zone private route tables. IPv4 goes through the NAT gateway; IPv6 goes through an
# egress-only internet gateway (NAT gateways are IPv4 only). Nothing owned by the Landing Zone is recreated:
# only routes are added to its route tables, and they disappear when this stack is destroyed.

locals {
  private_set  = toset(var.private_route_table_ids)
  database_set = var.include_database_route_tables ? setsubtract(toset(var.database_route_table_ids), local.private_set) : toset([])
  target_rtbs  = setunion(local.private_set, local.database_set)

  # Subnets that will gain egress = the ones associated with the target route tables (read from AWS, not assumed)
  gaining = toset(flatten([for rt in data.aws_route_table.target : [for a in rt.associations : a.subnet_id if a.subnet_id != ""]]))
  allowed = toset(concat(var.private_subnet_ids, var.database_subnet_ids))

  igw_public_rtbs = [for rt in data.aws_route_table.public : rt if anytrue([for r in rt.routes : startswith(r.gateway_id, "igw-")])]
  igw_subnets     = toset(flatten([for rt in local.igw_public_rtbs : [for a in rt.associations : a.subnet_id]]))

  vpc_has_ipv6 = anytrue([
    for association in data.aws_vpc.this.ipv6_cidr_block_associations :
    association.ipv6_cidr_block_state == "associated"
  ])
  ipv6_active = var.enable_ipv6

  database_subnets_gain_egress = length(setintersection(local.gaining, toset(var.database_subnet_ids))) > 0

  alarm_region_ok = var.alarm_topic_arn != null && try(split(":", var.alarm_topic_arn)[3], "") == var.region
}

data "aws_vpc" "this" {
  id = var.vpc_id
}

data "aws_subnet" "nat" {
  id = var.public_subnet_id
}

data "aws_route_table" "public" {
  for_each = toset(var.public_route_table_ids)

  route_table_id = each.value
}

data "aws_route_table" "target" {
  for_each = local.target_rtbs

  route_table_id = each.value
}

resource "terraform_data" "guard" {
  lifecycle {
    precondition {
      condition     = data.aws_subnet.nat.vpc_id == var.vpc_id
      error_message = "The chosen NAT subnet is not in the Landing Zone VPC."
    }
    precondition {
      condition     = contains(local.igw_subnets, var.public_subnet_id)
      error_message = "The chosen NAT subnet is not associated with a Landing Zone public route table that has an internet gateway route: a NAT gateway there would have no way out."
    }
    precondition {
      condition     = alltrue([for rt in data.aws_route_table.target : alltrue([for a in rt.associations : !a.main])])
      error_message = "A target route table is the VPC main route table, which would apply the NAT route to subnets that are not listed. Stopping."
    }
    precondition {
      condition     = length(setintersection(local.gaining, toset(var.public_subnet_ids))) == 0
      error_message = "A target route table is associated with a public subnet. The NAT route must only reach private subnets. Stopping."
    }
    precondition {
      condition     = length(setsubtract(local.gaining, local.allowed)) == 0
      error_message = "A target route table is associated with subnets that are not Landing Zone private or database subnets: ${join(", ", setsubtract(local.gaining, local.allowed))}."
    }
    precondition {
      condition = alltrue([
        for rt in data.aws_route_table.target : alltrue([
          for r in rt.routes : r.cidr_block != "0.0.0.0/0" || startswith(r.nat_gateway_id, "nat-")
        ])
      ])
      error_message = "A target route table already has an IPv4 default route that is not a NAT gateway (for example an internet gateway or a transit gateway). Refusing to replace it."
    }
    precondition {
      condition = alltrue([
        for rt in data.aws_route_table.target : alltrue([
          for r in rt.routes : r.ipv6_cidr_block != "::/0" || startswith(r.egress_only_gateway_id, "eigw-")
        ])
      ])
      error_message = "A target route table already has an IPv6 default route that is not an egress-only internet gateway. Refusing to replace it."
    }
    precondition {
      condition = !var.enable_ipv6 || local.vpc_has_ipv6

      error_message = "IPv6 egress is enabled, but the AWS Landing Zone VPC has no IPv6 CIDR."
    }
  }
}

# ---- IPv4: NAT gateway ----------------------------------------------------------------------------
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(var.tags, { Name = "${var.name_prefix}-nat-eip" })

  depends_on = [terraform_data.guard]
}

resource "aws_nat_gateway" "this" {
  allocation_id     = aws_eip.nat.id
  subnet_id         = var.public_subnet_id
  connectivity_type = "public"

  tags = merge(var.tags, { Name = "${var.name_prefix}-nat" })

  depends_on = [terraform_data.guard]
}

resource "aws_route" "ipv4_default" {
  for_each = local.target_rtbs

  route_table_id         = each.value
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this.id
}

# NAT64 (IPv6-only workloads reaching IPv4 hosts); needs DNS64 enabled on the subnets
resource "aws_route" "nat64" {
  for_each = var.enable_nat64_route && local.ipv6_active ? local.target_rtbs : toset([])

  route_table_id              = each.value
  destination_ipv6_cidr_block = "64:ff9b::/96"
  nat_gateway_id              = aws_nat_gateway.this.id
}

# ---- IPv6: egress-only internet gateway (outbound only, no inbound connections) ----------------------
resource "aws_egress_only_internet_gateway" "this" {
  count = local.ipv6_active ? 1 : 0

  vpc_id = var.vpc_id

  tags = merge(var.tags, { Name = "${var.name_prefix}-eigw" })

  depends_on = [terraform_data.guard]
}

resource "aws_route" "ipv6_default" {
  for_each = local.ipv6_active ? local.target_rtbs : toset([])

  route_table_id              = each.value
  destination_ipv6_cidr_block = "::/0"
  egress_only_gateway_id      = aws_egress_only_internet_gateway.this[0].id
}

# ---- Monitoring: the NAT gateway ran out of ports (too many connections to one destination) ---------
resource "aws_cloudwatch_metric_alarm" "port_allocation" {
  count = var.enable_monitoring && local.alarm_region_ok ? 1 : 0

  alarm_name          = "${var.name_prefix}-nat-port-allocation-errors"
  alarm_description   = "The NAT gateway could not allocate a source port. See docs/runbook.md, section Troubleshooting."
  namespace           = "AWS/NATGateway"
  metric_name         = "ErrorPortAllocation"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [var.alarm_topic_arn]
  tags                = var.tags

  dimensions = {
    NatGatewayId = aws_nat_gateway.this.id
  }
}
