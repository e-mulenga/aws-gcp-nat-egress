# One NAT per cloud, per environment. The count switches make each cloud optional (docs/WHEN-TO-DEPLOY.md):
# 1 = deploy, 0 = switch off and remove. Placement (primary or DR Region) is a single choice, never both.

module "aws_nat" {
  count  = var.deploy_aws_nat ? 1 : 0
  source = "./modules/aws_nat"

  name_prefix                   = local.name_prefix
  region                        = local.aws_region
  vpc_id                        = local.aws_net.vpc_id
  public_subnet_id              = local.public_subnet_id
  public_subnet_ids             = local.aws_net.public_subnet_ids
  private_subnet_ids            = local.aws_net.private_subnet_ids
  database_subnet_ids           = try(local.aws_net.database_subnet_ids, [])
  public_route_table_ids        = local.aws_net.public_route_table_ids
  private_route_table_ids       = local.aws_net.private_route_table_ids
  database_route_table_ids      = try(local.aws_net.database_route_table_ids, [])
  include_database_route_tables = var.include_database_route_tables
  enable_ipv6                   = var.enable_aws_ipv6_egress
  enable_nat64_route            = var.enable_aws_nat64_route
  enable_monitoring             = var.enable_monitoring
  alarm_topic_arn               = local.alert_topic_arn
  tags                          = local.tags
}

module "gcp_nat" {
  count  = var.deploy_gcp_nat ? 1 : 0
  source = "./modules/gcp_nat"

  project_id        = local.gcp_project_id
  name_prefix       = local.name_prefix
  region            = local.gcp_region
  network_self_link = module.lz_context.gcp.networking.vpc_self_link
  subnet_self_link  = try(one(values(local.gcp_nat_subnets)).self_link, "")
  ip_allocation     = var.gcp_nat_ip_allocation
  log_filter        = var.gcp_nat_log_filter
  min_ports_per_vm  = var.gcp_nat_min_ports_per_vm
  max_ports_per_vm  = var.gcp_nat_max_ports_per_vm
  enable_ipv6_check = var.enable_gcp_ipv6_check
  enable_monitoring = var.enable_monitoring
  ops_channel       = local.gcp_ops_channel
}
