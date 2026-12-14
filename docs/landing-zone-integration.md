# Landing Zone integration

![Landing zone integration](../architecture/diagrams/landing-zone-integration.png)

## Consumed (read-only)
- **AWS Landing Zone (contract "3"):** `networking[<Region>]`: `vpc_id`, `public_subnet_ids`, `public_route_table_ids`, `private_subnet_ids`, `private_route_table_ids`, `database_subnet_ids`, `database_route_table_ids`, `nat_public_ips`; `regions`; `shared_services.monitoring.topic_arn`.
- **GCP Landing Zone (schema "1"):** `landing_zone.project_id` and `regions`; `networking.vpc_self_link`, `networking.subnets`, `networking.nat_name`; `monitoring.notification_channels["ops"]`.

## Created here
NAT gateway, Elastic IP, default routes in Landing Zone route tables, egress-only internet gateway, alarm; Cloud Router, Cloud NAT, optional address, alert.

## Ownership notes
- Routes added to Landing Zone route tables belong to this stack and are removed on destroy. If you run the Landing Zone apply, it does not manage these routes; a route table Landing Zone change that sets its own routes inline could conflict, so keep routes out of the Landing Zone tables.
- The repository refuses to deploy where the Landing Zone already exports a NAT.

## Requests to the Landing Zone owner
1. For IPv6 on AWS: an IPv6 CIDR on the VPC and subnets (otherwise IPv6 is skipped and reported).
2. For IPv6 on GCP: dual-stack private subnet (`IPV4_IPV6`, external IPv6).
3. Optional: separate database route tables so database subnets do not share the private egress path.
4. Optional: DNS64 on subnets if NAT64 is wanted.
