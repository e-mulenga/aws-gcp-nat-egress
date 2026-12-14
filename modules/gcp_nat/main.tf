# One Cloud Router and one Cloud NAT in one region, attached to ONE Landing Zone private subnet only
# (source_subnetwork_ip_ranges_to_nat = LIST_OF_SUBNETWORKS), including that subnet's secondary ranges
# (GKE Pods and Services). Cloud NAT is IPv4 only; IPv6 egress comes from the subnet itself when it is
# dual-stack with external IPv6 (the Landing Zone owns the subnet), so this module only reports it.

locals {
  manual   = var.ip_allocation == "MANUAL_ONLY"
  logging  = var.log_filter != "NONE"
  alerting = var.enable_monitoring && var.ops_channel != null
}

data "google_compute_subnetwork" "served" {
  self_link = var.subnet_self_link
}

resource "terraform_data" "guard" {
  lifecycle {
    precondition {
      condition     = data.google_compute_subnetwork.served.region == var.region || endswith(data.google_compute_subnetwork.served.region, "/${var.region}")
      error_message = "The Landing Zone subnet is not in ${var.region}. Cloud NAT is regional and only serves subnets of its own region."
    }
  }
}

resource "google_compute_router" "this" {
  project = var.project_id
  name    = "${var.name_prefix}-router"
  region  = var.region
  network = var.network_self_link

  depends_on = [terraform_data.guard]
}

resource "google_compute_address" "nat" {
  count = local.manual ? 1 : 0

  project      = var.project_id
  name         = "${var.name_prefix}-nat-ip"
  region       = var.region
  address_type = "EXTERNAL"
  ip_version   = "IPV4"
}

resource "google_compute_router_nat" "this" {
  project = var.project_id
  name    = "${var.name_prefix}-nat"
  router  = google_compute_router.this.name
  region  = var.region

  nat_ip_allocate_option = var.ip_allocation
  nat_ips                = local.manual ? [google_compute_address.nat[0].self_link] : null

  # Only the Landing Zone private subnet in this region, primary and secondary ranges
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = var.subnet_self_link
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  enable_dynamic_port_allocation      = true
  enable_endpoint_independent_mapping = false
  min_ports_per_vm                    = var.min_ports_per_vm
  max_ports_per_vm                    = var.max_ports_per_vm

  dynamic "log_config" {
    for_each = local.logging ? [1] : []

    content {
      enable = true
      filter = var.log_filter
    }
  }
}

resource "google_monitoring_alert_policy" "nat_exhaustion" {
  count = local.alerting ? 1 : 0

  project               = var.project_id
  display_name          = "${var.name_prefix} Cloud NAT dropped packets (out of resources)"
  combiner              = "OR"
  notification_channels = [var.ops_channel]

  conditions {
    display_name = "Cloud NAT is dropping packets because it ran out of ports or addresses"

    condition_threshold {
      filter          = "resource.type=\"nat_gateway\" AND resource.labels.gateway_name=\"${google_compute_router_nat.this.name}\" AND metric.type=\"router.googleapis.com/nat/dropped_sent_packets_count\" AND metric.labels.reason=\"OUT_OF_RESOURCES\""
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      duration        = "300s"

      aggregations {
        alignment_period   = "300s"
        per_series_aligner = "ALIGN_DELTA"
      }
    }
  }

  alert_strategy {
    auto_close = "1800s"
  }

  documentation {
    content   = "Cloud NAT ${google_compute_router_nat.this.name} dropped packets. See docs/runbook.md, section Troubleshooting."
    mime_type = "text/markdown"
  }
}
