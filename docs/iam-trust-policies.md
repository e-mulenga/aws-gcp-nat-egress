# Permissions

This repository creates no IAM roles, no service accounts and no trust policies. It needs these permissions on the deploying identity (also printed by the `required_landing_zone_permissions` output).

**AWS:** `ec2:CreateNatGateway`, `ec2:DeleteNatGateway`, `ec2:DescribeNatGateways`, `ec2:AllocateAddress`, `ec2:ReleaseAddress`, `ec2:DescribeAddresses`, `ec2:CreateRoute`, `ec2:DeleteRoute`, `ec2:DescribeRouteTables`, `ec2:DescribeSubnets`, `ec2:DescribeVpcs`, egress-only internet gateway create, delete and describe, `ec2:CreateTags`, `ec2:DeleteTags`, `cloudwatch:PutMetricAlarm`, `cloudwatch:DeleteAlarms`, `cloudwatch:DescribeAlarms`.

**GCP:** `roles/compute.networkAdmin` (Cloud Router, Cloud NAT, address) and `roles/monitoring.alertPolicyEditor`.

Scope the AWS permissions to the Landing Zone VPC and the environment tags where your policy model allows.
