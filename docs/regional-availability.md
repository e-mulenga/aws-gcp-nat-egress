# Regional availability

Record the source and the check date for every service relied on; never assume. Checked 2026-12-14.

| Item | Status | Source |
|---|---|---|
| NAT gateway in af-south-1 and eu-west-1 | Not confirmed on a regional list here; the apply fails with a clear error if it is not offered | https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html |
| NAT gateway price in af-south-1 and eu-west-1 | Not confirmed (the page lists US East only) | https://aws.amazon.com/vpc/pricing/ |
| Egress-only internet gateway | Core VPC feature; no regional restriction known | https://docs.aws.amazon.com/vpc/latest/userguide/egress-only-internet-gateway.html |
| Regional NAT gateway (availability mode) | Not confirmed in af-south-1; not used | AWS VPC documentation |
| Cloud NAT in africa-south1 and europe-west1 | Not confirmed on a regional list here; the apply fails clearly if not | https://cloud.google.com/nat/docs/overview |
| Cloud NAT price | USD 0.045 per GiB, same in all regions; gateway rate per VM per hour | https://cloud.google.com/nat/pricing |
| AWS regional services list | Reference | https://aws.amazon.com/about-aws/global-infrastructure/regional-product-services/ |

Approved regions: af-south-1 (primary) and eu-west-1 (DR) on AWS; africa-south1 (primary) and europe-west1 (DR) on GCP.

![Regional placement](../architecture/diagrams/regional-placement.png)
