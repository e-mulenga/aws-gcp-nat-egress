variable "name_prefix" {
  description = "Resource name prefix, <project>-<environment>"
  type        = string
}

variable "region" {
  description = "AWS Region of the NAT gateway (used to place the alarm)"
  type        = string
}

variable "vpc_id" {
  description = "Landing Zone VPC id in this Region"
  type        = string
}

variable "public_subnet_id" {
  description = "The one Landing Zone public subnet that hosts the zonal NAT gateway"
  type        = string
}

variable "public_subnet_ids" {
  description = "All Landing Zone public subnet ids in this Region (must never receive a NAT route)"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Landing Zone private subnet ids in this Region"
  type        = list(string)
}

variable "database_subnet_ids" {
  description = "Landing Zone database subnet ids in this Region"
  type        = list(string)
  default     = []
}

variable "public_route_table_ids" {
  description = "Landing Zone public route table ids (they hold the internet gateway route the NAT gateway needs)"
  type        = list(string)
}

variable "private_route_table_ids" {
  description = "Landing Zone private route table ids that receive the default routes"
  type        = list(string)
}

variable "database_route_table_ids" {
  description = "Landing Zone database route table ids"
  type        = list(string)
  default     = []
}

variable "include_database_route_tables" {
  description = "Also add the default routes to database route tables that are separate from the private ones"
  type        = bool
  default     = false
}

variable "enable_ipv6" {
  description = "Add an egress-only internet gateway and ::/0 routes when the VPC has an IPv6 CIDR"
  type        = bool
  default     = true
}

variable "enable_nat64_route" {
  description = "Route 64:ff9b::/96 to the NAT gateway (needs DNS64 on the subnets, which the Landing Zone owns)"
  type        = bool
  default     = false
}

variable "enable_monitoring" {
  description = "Create the port-allocation alarm"
  type        = bool
  default     = true
}

variable "alarm_topic_arn" {
  description = "Landing Zone SNS topic for the alarm (must be in the same Region as the NAT gateway)"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags for the resources created here"
  type        = map(string)
  default     = {}
}
