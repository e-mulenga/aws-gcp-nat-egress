output "router_name" {
  description = "Cloud Router name"
  value       = google_compute_router.this.name
}

output "nat_name" {
  description = "Cloud NAT name (the Landing Zone networking.nat_name equivalent, for consumers such as the task manager)"
  value       = google_compute_router_nat.this.name
}

output "region" {
  description = "Region of the Cloud NAT"
  value       = var.region
}

output "served_subnet" {
  description = "The one subnet Cloud NAT serves (primary and secondary ranges)"
  value       = var.subnet_self_link
}

output "nat_ip" {
  description = "Reserved static NAT address when ip_allocation is MANUAL_ONLY, otherwise null (Google allocates addresses; see gcloud compute routers get-nat-ip-info)"
  value       = local.manual ? google_compute_address.nat[0].address : null
}

output "ipv6" {
  description = "IPv6 mode of the served subnet. Cloud NAT is IPv4 only."
  value = var.enable_ipv6_check ? {
    stack_type       = data.google_compute_subnetwork.served.stack_type
    ipv6_access_type = data.google_compute_subnetwork.served.ipv6_access_type
    dual_stack       = data.google_compute_subnetwork.served.stack_type == "IPV4_IPV6"
    note             = data.google_compute_subnetwork.served.stack_type == "IPV4_IPV6" ? "Dual-stack subnet: VMs reach the IPv6 internet directly with their own external IPv6 addresses (firewall rules control it), not through Cloud NAT" : "IPv4-only subnet: IPv6 egress needs the Landing Zone to make the subnet dual-stack (stack_type IPV4_IPV6, ipv6_access_type EXTERNAL)"
  } : null
}

output "alert_created" {
  description = "Whether the exhaustion alert was created"
  value       = length(google_monitoring_alert_policy.nat_exhaustion) > 0
}
