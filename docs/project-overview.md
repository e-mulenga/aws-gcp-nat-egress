# Project overview

![Executive architecture](../architecture/diagrams/executive-architecture.png)

`aws-gcp-nat-egress` deploys the two pieces the Landing Zones deliberately leave out: outbound internet access through a NAT gateway on AWS and Cloud NAT on GCP. It consumes both Landing Zones through remote state and creates only the gateway, the address, the default routes, and a monitoring alarm per cloud.

## Components
- `modules/lz_context`: read-only view of both Landing Zones with contract checks.
- `modules/aws_nat`: NAT gateway, Elastic IP, default routes, egress-only gateway for IPv6, alarm.
- `modules/gcp_nat`: Cloud Router, Cloud NAT, optional static address, alert, IPv6 report.
- `scripts/egress.sh`: switch the NATs on or off for an environment.

## Single NAT per environment
Each environment has its own state key and each cloud has one NAT resource behind a count switch and one placement choice (primary or DR). See [DECISIONS.md](DECISIONS.md).
