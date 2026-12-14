# Architecture decisions

| # | Decision | Reason |
|---|---|---|
| 1 | One state per environment, one NAT per cloud | A single state key per environment plus one `aws_nat_gateway` and one `google_compute_router_nat` in the code means two NATs cannot exist in one environment. |
| 2 | Count switches `deploy_aws_nat` and `deploy_gcp_nat` at module level | Switch a cloud on or off without touching anything else; destroy order is correct (routes first, then the gateway). |
| 3 | Placement variable (`primary` or `dr`) instead of two NATs | Satisfies "one NAT per environment" while allowing the DR Region to host it when needed. |
| 4 | Zonal NAT gateway in one public subnet | Cheapest, and the Landing Zone has one shared private route table. A single Availability Zone is a known trade-off (see [dr-and-resilience.md](dr-and-resilience.md)). |
| 5 | Add routes to Landing Zone route tables rather than create new tables | Subnet associations belong to the Landing Zone; only a default route is added and it is removed on destroy. |
| 6 | Read the real subnet associations from AWS and refuse unsafe cases | The plan stops if a target table is the main table, touches a public subnet, touches a subnet that is not a Landing Zone private or database subnet, or already has a different default route. |
| 7 | Database subnets: reported, not hidden | In the current Landing Zone the database and private subnets share one route table, so database subnets also gain egress. The `database_subnets_gain_egress` output says so. |
| 8 | Cloud NAT uses `LIST_OF_SUBNETWORKS` with one subnet | It can never serve a subnet other than the chosen one. `ALL_IP_RANGES` is used so GKE Pod and Service ranges are covered. |
| 9 | Dynamic port allocation, endpoint-independent mapping off | Fewer port-exhaustion problems for a small number of VMs; Google's recommended pairing. |
| 10 | IPv6 uses the native mechanism, not NAT | NAT gateways and Cloud NAT are IPv4 only (see [ipv6.md](ipv6.md)). |
| 11 | Refuse to deploy where the Landing Zone already exports a NAT | The Landing Zone owns it; this repository never duplicates it. |
