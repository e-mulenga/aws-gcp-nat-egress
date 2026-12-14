# When to deploy

**Deploy this only when resources in the private subnets need to reach the internet. Switch it off when they do not: it bills by the hour.**

## Deploy when
- Nodes or pods must pull images or packages from public registries and mirrors.
- A workload calls an external API, SaaS or webhook target.
- A GKE workload reads from AWS through federation (it needs to reach the AWS STS and S3 endpoints), or an AWS workload calls Google endpoints.
- Operating-system patching or tooling downloads run from private subnets.
- A dev lab needs a quick outbound test.

## Do not deploy when
- Workloads only talk to AWS services that have a gateway endpoint (S3, DynamoDB) or an interface endpoint.
- Workloads only talk to Google APIs through Private Google Access.
- Nothing is running in the private subnets.

## Cheaper alternatives to consider first
- AWS: VPC endpoints for the specific services (interface endpoints cost per hour too, but are cheaper than a NAT gateway when only a few services are needed).
- GCP: Private Google Access on the subnet (no NAT needed for Google APIs).
- Dev only: place the workload in a public subnet with a public IP (not for test or prod).

## How to switch on and off
```bash
scripts/egress.sh dev on        # both clouds
scripts/egress.sh dev off aws   # one cloud only
```
`off` removes the default routes first and then the gateway and its address, so billing stops. The AWS Elastic IP is released, so a new address is issued next time: re-add it to any external allow-list.

## Cost in one line
Roughly USD 0.05 an hour for the AWS gateway and address (US East reference rate) plus USD 0.045 per GB, and a few cents an hour on GCP, plus USD 0.045 per GiB. Details and monthly figures in [finops-and-kms.md](finops-and-kms.md).

![Network connectivity](../architecture/diagrams/network-connectivity.png)
