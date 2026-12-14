# NAT design

## AWS
One `aws_nat_gateway` (public connectivity) with one Elastic IP in one Landing Zone public subnet (`nat_public_subnet_index`, default the first Availability Zone). The subnet must be associated with a public route table that has an internet gateway route; the plan checks this. Default routes (`0.0.0.0/0`) go to the Landing Zone private route tables only. Database route tables are added only when they are separate and `include_database_route_tables` is true.

## GCP
One Cloud Router and one Cloud NAT in the chosen region. Source is `LIST_OF_SUBNETWORKS` with the single Landing Zone private subnet of that region, all its IP ranges. Dynamic port allocation between `gcp_nat_min_ports_per_vm` and `gcp_nat_max_ports_per_vm`. Logging defaults to errors only.

## One NAT per environment
A state per environment, one NAT resource per cloud, a count switch, and a placement choice. Never both Regions.

![Landing zone integration](../architecture/diagrams/landing-zone-integration.png)
