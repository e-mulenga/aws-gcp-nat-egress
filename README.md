# 🌐 aws-gcp-nat-egress

Controlled, outbound-only internet access for both Landing Zones: a **NAT gateway on AWS** and **Cloud NAT on GCP**, attached to the right subnets in the right region only, with **IPv6** handled natively on each cloud. One NAT per cloud, per environment, switched on and off with a count.

![Executive architecture](architecture/diagrams/executive-architecture.png)

## 📌 Architecture overview

- **AWS:** one NAT gateway with one Elastic IP in one Landing Zone public subnet. Default routes (`0.0.0.0/0`) are added to the Landing Zone private route tables only. IPv6 uses an egress-only internet gateway (`::/0`).
- **GCP:** one Cloud Router and one Cloud NAT in one region, serving one Landing Zone private subnet (including its GKE secondary ranges). IPv6 comes from a dual-stack subnet and is reported.
- **One per environment:** one state per environment, one NAT resource per cloud, a count switch (`deploy_aws_nat`, `deploy_gcp_nat`) and one placement choice per cloud (`primary` or `dr`).
- **Safe by construction:** the plan stops if a route table touches a public subnet, is the main table, serves unknown subnets, or already has another default route.

![Network connectivity](architecture/diagrams/network-connectivity.png)

![Landing zone integration](architecture/diagrams/landing-zone-integration.png)

![Outbound traffic flows](architecture/diagrams/nat-traffic-flows.png)

![Security architecture](architecture/diagrams/security-architecture.png)

More: [DR](architecture/diagrams/dr-resilience.png), [regions](architecture/diagrams/regional-placement.png), [IPv6](architecture/diagrams/ipv6-egress.png).

## 🎯 Purpose

Both Landing Zones are private and have no NAT. This repository adds egress when workloads in private subnets need the internet, and removes it when they do not.

## ⏱️ When to deploy

**Deploy this only when your resources need an internet connection** (public registries and package mirrors, external APIs, cross-cloud federated calls such as a GKE pod reading from AWS, patching). It bills by the hour, so switch it off when the need ends:

```bash
scripts/egress.sh dev on
scripts/egress.sh dev off
```

If workloads only use S3 or DynamoDB gateway endpoints, interface endpoints, or Google Private Google Access, do not deploy it. Full guidance: [docs/WHEN-TO-DEPLOY.md](docs/WHEN-TO-DEPLOY.md).

## ✅ Prerequisites

- Terraform `>= 1.10.0` (CI uses `1.15.x`), `aws` and `gcloud` CLIs, `bash`.
- AWS Landing Zone (contract "3") and GCP Landing Zone (schema "1") applied for the same environment.
- Permissions listed in [docs/iam-trust-policies.md](docs/iam-trust-policies.md).

## 🔗 Dependencies

| Dependency | Used for |
|---|---|
| AWS Landing Zone remote state | VPC, public and private subnets, route tables, alert topic |
| GCP Landing Zone remote state | Project, VPC, private subnet, ops channel |

## 🧱 Landing Zone dependencies

Read-only. Requests to the Landing Zone owner (IPv6 CIDRs, dual-stack subnet, separate database route tables) are in [docs/landing-zone-integration.md](docs/landing-zone-integration.md). The repository refuses to deploy where a Landing Zone already exports a NAT.

## 🔄 Shared resources consumed

AWS: VPC id, one public subnet, public and private route tables, database route tables (optional), alert topic. GCP: project, VPC, the private subnet of the chosen region, ops notification channel.

## 🚀 Deployment

```bash
cp environments/common.tfvars.example environments/common.tfvars
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars
cp environments/dev/backend.hcl.example environments/dev/backend.hcl
scripts/validate.sh
scripts/tf.sh dev init
scripts/tf.sh dev plan
scripts/tf.sh dev apply
scripts/tf.sh dev output Outputs
```

## 📖 Instructions

1. Check `Outputs.aws.subnets_gaining_egress` lists only the subnets you expect, and `Outputs.gcp.served_subnet` is the right one.
2. Test from a private workload: `curl -s https://checkip.amazonaws.com` returns the NAT address.
3. Switch off when finished: `scripts/egress.sh dev off`.
4. Move to the DR Region by setting `aws_nat_placement` or `gcp_nat_placement` to `dr` (never both Regions).

## 🔢 IPv6

NAT gateways and Cloud NAT are IPv4 only. On AWS an egress-only internet gateway carries `::/0` (skipped if the VPC has no IPv6 CIDR; optional NAT64 route). On GCP a dual-stack subnet with external IPv6 reaches the internet directly and the repository reports its mode. Details: [docs/ipv6.md](docs/ipv6.md).

## 🔐 Security controls

- **Encryption:** Dev/Test use AWS-managed keys, Prod uses CMK where governance requires, following the LZ key_strategy. On GCP, dev and test use Google-managed keys; prod requires customer-managed keys (CMEK). This repository creates no keys and stores no data.
- Outbound only: replies are allowed, inbound connections are not; the IPv6 gateway is egress-only.
- Plan-time guards on route tables and subnets; Cloud NAT serves exactly one subnet.
- Nothing owned by a Landing Zone is recreated; no account IDs, project IDs or secrets in the repository.
- CI scanners: tfsec, Checkov, Trivy and Gitleaks. See [docs/threat-model.md](docs/threat-model.md).

## 💰 Cost considerations

Estimated list prices, 730 hours a month. Confirm current rates.

| Item | Rate (USD) | Per month, always on (730 h) |
|---|---|---|
| AWS NAT gateway, hourly | 0.045 per hour (US East reference rate) | 32.85 |
| AWS NAT gateway, data processed | 0.045 per GB | depends on traffic |
| AWS public IPv4 address (the NAT Elastic IP) | 0.005 per hour | 3.65 |
| AWS egress-only internet gateway (IPv6) | no hourly charge | 0 |
| AWS CloudWatch alarm | about 0.10 per alarm per month | 0.10 |
| GCP Cloud NAT gateway, per VM using it | 0.0014 per VM per hour, flat 0.044 per hour above 32 VMs | 1.02 per VM, at most about 32.12 |
| GCP Cloud NAT data processed | 0.045 per GiB (same in all regions) | depends on traffic |
| GCP external IP used by the NAT | 0.005 per hour per address | 3.65 per address |
| GCP Cloud Router | no charge listed on the Cloud NAT pricing page | 0 |
| IPv6 on GCP (dual-stack subnet) | no NAT charge: no NAT is involved | 0 |

- **AWS:** about USD 36.50 a month always on (gateway 32.85 + address 3.65) plus USD 0.045 per GB. The Cape Town and Ireland rates were not published on the page I could read (only US East): check the [AWS VPC pricing page](https://aws.amazon.com/vpc/pricing/).
- **GCP:** USD 0.0014 per VM per hour (at most about USD 32 a month), USD 3.65 per external address, USD 0.045 per GiB ([Cloud NAT pricing](https://cloud.google.com/nat/pricing)). Three nodes cost about USD 6.70 a month.
- **Both always on:** about USD 43 a month before data. **A 4-hour lab:** about USD 0.23 plus data. This is why you should switch it off between sessions. See [docs/finops-and-kms.md](docs/finops-and-kms.md).

## 📚 Documentation

[Business case](docs/BUSINESS-CASE.md) · [Decisions](docs/DECISIONS.md) · [Issues resolved](docs/ISSUES-RESOLVED.md) · [Project overview](docs/project-overview.md) · [When to deploy](docs/WHEN-TO-DEPLOY.md) · [NAT design](docs/nat-design.md) · [IPv6](docs/ipv6.md) · [Threat model](docs/threat-model.md) · [DR and resilience](docs/dr-and-resilience.md) · [FinOps and keys](docs/finops-and-kms.md) · [Testing](docs/testing-strategy.md) · [Roadmap](docs/roadmap.md) · [Regional availability](docs/regional-availability.md) · [Landing Zone integration](docs/landing-zone-integration.md) · [Runbook](docs/runbook.md) · [Connection model](docs/connection-model.md) · [Permissions](docs/iam-trust-policies.md) · [Audit and monitoring](docs/audit-and-monitoring.md) · [Enterprise upgrade path](docs/enterprise-upgrade-path.md) · [Well-Architected mapping](docs/well-architected-mapping.md)

## 📄 Licence

See [LICENSE](LICENSE).

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer
- 🌐 [![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- 💻 [![GitHub Profile](https://img.shields.io/badge/GitHub-e--mulenga-181717?style=flat&logo=github)](https://github.com/e-mulenga)

---
