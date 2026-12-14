variable "project_name" {
  description = "Short project name used in resource names (<project>-<environment>)"
  type        = string
  default     = "nat-egress"
}

variable "environment" {
  description = "Environment: dev, test or prod (one state, and so one NAT per cloud, per environment)"
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "owner" {
  description = "Owner tag value"
  type        = string
}

variable "cost_center" {
  description = "Cost centre tag value"
  type        = string
}

variable "primary_region" {
  description = "Approved AWS primary Region"
  type        = string
  default     = "af-south-1"
}

variable "dr_region" {
  description = "Approved AWS DR Region"
  type        = string
  default     = "eu-west-1"
}

variable "gcp_primary_region" {
  description = "Approved GCP primary region"
  type        = string
  default     = "africa-south1"
}

variable "gcp_dr_region" {
  description = "Approved GCP DR region"
  type        = string
  default     = "europe-west1"
}

variable "gcp_impersonate_service_account" {
  description = "Optional: Landing Zone Terraform service account to impersonate for local runs"
  type        = string
  default     = null
}

# ---- On/off switches: deploy only while resources need the internet (docs/WHEN-TO-DEPLOY.md) ----
variable "deploy_aws_nat" {
  description = "Create the AWS NAT gateway and the default routes. Set to false and apply to switch it off (the routes go first, then the gateway and its address)."
  type        = bool
  default     = false
}

variable "deploy_gcp_nat" {
  description = "Create the Cloud Router and Cloud NAT. Set to false and apply to switch it off."
  type        = bool
  default     = false
}

variable "aws_nat_placement" {
  description = "Where the single AWS NAT gateway lives: the primary Region or the DR Region. Never both."
  type        = string
  default     = "primary"

  validation {
    condition     = contains(["primary", "dr"], var.aws_nat_placement)
    error_message = "aws_nat_placement must be primary or dr."
  }
}

variable "gcp_nat_placement" {
  description = "Where the single Cloud NAT lives: the primary region or the DR region. Never both."
  type        = string
  default     = "primary"

  validation {
    condition     = contains(["primary", "dr"], var.gcp_nat_placement)
    error_message = "gcp_nat_placement must be primary or dr."
  }
}

# ---- AWS options ----
variable "nat_public_subnet_index" {
  description = "Which Landing Zone public subnet (0 = first Availability Zone) hosts the zonal NAT gateway"
  type        = number
  default     = 0

  validation {
    condition     = var.nat_public_subnet_index >= 0 && var.nat_public_subnet_index == floor(var.nat_public_subnet_index)
    error_message = "nat_public_subnet_index must be a whole number, 0 or more."
  }
}

variable "include_database_route_tables" {
  description = "Also add the default route to the Landing Zone database route tables when they are separate from the private ones. When they are shared (the current Landing Zone) the database subnets get egress anyway: see the database_subnets_gain_egress output."
  type        = bool
  default     = false
}

variable "enable_monitoring" {
  description = "Create the alarms: NAT gateway port-allocation errors (AWS) and Cloud NAT resource-exhaustion drops (GCP)"
  type        = bool
  default     = true
}

# ---- GCP options ----
variable "gcp_nat_ip_allocation" {
  description = "AUTO_ONLY lets Google allocate and scale the NAT addresses. MANUAL_ONLY reserves one static address so the egress IP is stable (for allow-lists)."
  type        = string
  default     = "AUTO_ONLY"

  validation {
    condition     = contains(["AUTO_ONLY", "MANUAL_ONLY"], var.gcp_nat_ip_allocation)
    error_message = "gcp_nat_ip_allocation must be AUTO_ONLY or MANUAL_ONLY."
  }
}

variable "gcp_nat_log_filter" {
  description = "Cloud NAT logging: ERRORS_ONLY (cheapest useful), TRANSLATIONS_ONLY, ALL, or NONE to turn logging off"
  type        = string
  default     = "ERRORS_ONLY"

  validation {
    condition     = contains(["ERRORS_ONLY", "TRANSLATIONS_ONLY", "ALL", "NONE"], var.gcp_nat_log_filter)
    error_message = "gcp_nat_log_filter must be ERRORS_ONLY, TRANSLATIONS_ONLY, ALL or NONE."
  }
}

variable "gcp_nat_min_ports_per_vm" {
  description = "Minimum NAT ports per VM (dynamic port allocation starts here)"
  type        = number
  default     = 64
}

variable "gcp_nat_max_ports_per_vm" {
  description = "Maximum NAT ports per VM (dynamic port allocation grows up to here)"
  type        = number
  default     = 1024
}

# ---- IPv6 ----
variable "enable_aws_ipv6_egress" {
  description = "AWS IPv6: add an egress-only internet gateway and a ::/0 route to the same private route tables. NAT gateways are IPv4 only, so IPv6 uses this instead. Skipped (and reported in the outputs) when the Landing Zone VPC has no IPv6 CIDR."
  type        = bool
  default     = true
}

variable "enable_aws_nat64_route" {
  description = "AWS IPv6-only workloads: route 64:ff9b::/96 (the NAT64 prefix) to the NAT gateway. It only works where the Landing Zone subnets have DNS64 enabled; leave false otherwise."
  type        = bool
  default     = false
}

variable "enable_gcp_ipv6_check" {
  description = "GCP IPv6: report whether the Landing Zone subnet is dual-stack with external IPv6. Cloud NAT is IPv4 only, so nothing is created for IPv6 here."
  type        = bool
  default     = true
}
