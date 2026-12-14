# Roadmap

1. One NAT per Availability Zone with per-zone route tables (needs Landing Zone route tables per zone).
2. Regional NAT gateway option once it is confirmed in af-south-1.
3. Egress filtering: AWS Network Firewall or DNS firewall, and GCP firewall egress policies and Secure Web Proxy.
4. NAT64 and DNS64 on the Landing Zone subnets for IPv6-only workloads.
5. Scheduled switch-off (for example a nightly `scripts/egress.sh off`) once scheduled tasks are available.
6. Publish the Cloud NAT name so the task manager can consume it from this repository's state.
