# Threat model

![Security architecture](../architecture/diagrams/security-architecture.png)

| Threat | Control |
|---|---|
| Unintended subnets gain internet access | Route tables are read from AWS; the plan refuses public subnets, the main table, and subnets that are not Landing Zone private or database subnets. Cloud NAT serves one subnet. |
| Inbound access from the internet | NAT gateway and Cloud NAT allow replies only; the IPv6 gateway is egress-only. |
| Data exfiltration through the NAT | Out of scope of the NAT itself: use security groups, firewall egress rules, DNS filtering and flow logs owned by the Landing Zones. Listed in [roadmap.md](roadmap.md). |
| Overriding an existing default route | Guard refuses a non-NAT default route. |
| Port exhaustion denial of service | Dynamic port allocation (GCP), alarms on both clouds. |
| Cost abuse | On/off switches, alarms, and the documented cost per hour. |
| Secrets in the repository | Gitleaks, Trivy and the posture test (no account IDs, project IDs or domains). |
