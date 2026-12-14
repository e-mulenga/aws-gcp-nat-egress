# Business case

## Problem
Both Landing Zones are private by design: the AWS Landing Zone has no NAT gateway and the GCP Landing Zone has no Cloud NAT. Private workloads therefore cannot reach the internet (public registries, package mirrors, external APIs, the AWS and Google token services from the other cloud).

## Outcome
One small repository adds controlled, outbound-only internet access, on demand, to the right subnets only:
- one NAT gateway per environment on AWS, and one Cloud NAT per environment on GCP, each switchable with a count;
- default routes added only to the Landing Zone private route tables (AWS) and one private subnet (GCP);
- IPv6 handled the native way on each cloud (egress-only gateway on AWS, dual-stack subnet on GCP).

## Why it is a separate repository
Egress costs money every hour it exists, and most of the time a dev environment does not need it. Keeping it separate lets you switch it on for a session and off afterwards without touching any workload stack. See [WHEN-TO-DEPLOY.md](WHEN-TO-DEPLOY.md) and [finops-and-kms.md](finops-and-kms.md).

## Portfolio value
Shows consumption of two Landing Zones, plan-time safety guards, cost-aware design, and dual-stack networking on both clouds.
