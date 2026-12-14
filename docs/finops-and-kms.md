# FinOps and keys

## Cost of this addition
These are estimates from the published list prices; always-on figures assume 730 hours a month. Confirm current rates before relying on them.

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

**AWS rate caveat:** the AWS pricing page I could read lists the NAT gateway rate only for US East (Ohio). The Cape Town (af-south-1) and Ireland (eu-west-1) rates are not confirmed here and may be higher: check the [AWS VPC pricing page](https://aws.amazon.com/vpc/pricing/) or the AWS Pricing Calculator.

### Always-on example (one environment)
| Cloud | Fixed per month | Notes |
|---|---|---|
| AWS | about 36.50 (gateway 32.85 + address 3.65) | plus 0.045 per GB; plus 0.10 for the alarm |
| GCP, 3 VMs or nodes | about 6.70 (3 x 1.02 + one address 3.65) | plus 0.045 per GiB |
| Both | about 43 | before data processing and internet data transfer |

### On-demand example (a 4-hour lab)
AWS about USD 0.20 (4 h x 0.05) and GCP about USD 0.03, plus data. This is why [WHEN-TO-DEPLOY.md](WHEN-TO-DEPLOY.md) recommends switching it off between sessions.

### Data costs
NAT data processing is charged on every GB that passes, on top of normal internet data transfer out. Traffic to S3 and DynamoDB should use the gateway endpoints (already in the AWS Landing Zone) and Google APIs should use Private Google Access, so it never crosses a NAT.

### Levers
`deploy_aws_nat` and `deploy_gcp_nat` (counts), `scripts/egress.sh`, `gcp_nat_log_filter`, one NAT only, the placement choice.

## Keys
Dev/Test use AWS-managed keys, Prod uses CMK where governance requires, following the LZ key_strategy. On GCP, dev and test use Google-managed keys; prod requires customer-managed keys (CMEK). This repository creates no keys and encrypts nothing itself: NAT gateways and Cloud NAT process traffic and do not store data. Log data written by Cloud NAT follows the Landing Zone log bucket settings.
