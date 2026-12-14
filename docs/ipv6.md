# IPv6

![IPv6 egress](../architecture/diagrams/ipv6-egress.png)

NAT gateways and Cloud NAT are **IPv4 only**, so IPv6 is handled the native way on each cloud.

## AWS
- If the Landing Zone VPC has an IPv6 CIDR, an **egress-only internet gateway** is created and `::/0` is routed to it in the same private route tables that get the IPv4 NAT route. It allows outbound IPv6 and replies, and blocks inbound connections. It has no hourly charge.
- If the VPC has no IPv6 CIDR, IPv6 is skipped and the `ipv6` output says why. Subnets also need IPv6 CIDRs and workloads need IPv6 addresses (Landing Zone side).
- Optional `enable_aws_nat64_route`: routes the NAT64 prefix `64:ff9b::/96` to the NAT gateway so IPv6-only workloads can reach IPv4 hosts. It only works where DNS64 is enabled on the subnets, which the Landing Zone owns.
- Controlled by `enable_aws_ipv6_egress` (default true).

## GCP
- Cloud NAT does not translate IPv6. Where the Landing Zone subnet is dual-stack (`IPV4_IPV6`) with **external** IPv6, VMs get their own external IPv6 addresses and reach the internet directly; inbound is controlled by firewall rules (default deny ingress).
- This repository does not change the subnet (the Landing Zone owns it). It reads the subnet's `stack_type` and `ipv6_access_type` and reports them in the `ipv6` output. Controlled by `enable_gcp_ipv6_check`.
- Make sure the Landing Zone firewall rules do not allow unwanted inbound IPv6.

## Cost
No extra NAT charge for IPv6 on either cloud. This also makes IPv6 the cheaper path where destinations support it, because it avoids NAT data processing. Standard internet data transfer applies.
