# Enterprise upgrade path

1. One NAT per zone and a route table per zone (production resilience).
2. Centralised egress through a dedicated egress VPC and Transit Gateway, with an inspection layer.
3. Egress allow-lists: Network Firewall domain rules, GCP Secure Web Proxy.
4. Reserved NAT addresses on both clouds for partner allow-lists.
5. Scheduled on and off windows and budget alerts per environment.
6. NAT64 and DNS64 for IPv6-only workloads.
