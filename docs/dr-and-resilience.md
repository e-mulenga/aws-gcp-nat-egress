# DR and resilience

![DR and resilience](../architecture/diagrams/dr-resilience.png)

- **One NAT per cloud, per environment.** `aws_nat_placement` and `gcp_nat_placement` choose primary or DR. To move, change the value and apply: the old gateway and routes are removed and new ones created.
- **AWS single Availability Zone.** A zonal NAT gateway is an Availability Zone dependency: if that zone fails, private subnets in all zones lose outbound access (the Landing Zone has one shared private route table). Fine for dev; for production use one NAT per zone with a route table per zone (the Landing Zone would need to provide the tables) or consider the Regional NAT gateway (not confirmed in af-south-1, see [regional-availability.md](regional-availability.md)).
- **GCP Cloud NAT is regional and managed by Google**, so it has no zonal dependency inside its region.
- Outbound access is not on the critical path of the workloads' own recovery: workloads that only use private endpoints keep running when egress is off.
