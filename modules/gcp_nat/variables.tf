variable "project_id" {
  description = "GCP project id from the Landing Zone"
  type        = string
}

variable "name_prefix" {
  description = "Resource name prefix, <project>-<environment>"
  type        = string
}

variable "region" {
  description = "Region of the Cloud Router and Cloud NAT"
  type        = string
}

variable "network_self_link" {
  description = "Landing Zone VPC self link"
  type        = string
}

variable "subnet_self_link" {
  description = "The one Landing Zone private subnet in this region that Cloud NAT serves"
  type        = string
}

variable "ip_allocation" {
  description = "AUTO_ONLY or MANUAL_ONLY (one reserved static address)"
  type        = string
  default     = "AUTO_ONLY"
}

variable "log_filter" {
  description = "ERRORS_ONLY, TRANSLATIONS_ONLY, ALL or NONE"
  type        = string
  default     = "ERRORS_ONLY"
}

variable "min_ports_per_vm" {
  description = "Minimum NAT ports per VM"
  type        = number
  default     = 64
}

variable "max_ports_per_vm" {
  description = "Maximum NAT ports per VM (dynamic port allocation)"
  type        = number
  default     = 1024
}

variable "enable_ipv6_check" {
  description = "Report the IPv6 mode of the subnet"
  type        = bool
  default     = true
}

variable "enable_monitoring" {
  description = "Create the resource-exhaustion alert"
  type        = bool
  default     = true
}

variable "ops_channel" {
  description = "Landing Zone ops notification channel (optional)"
  type        = string
  default     = null
}
