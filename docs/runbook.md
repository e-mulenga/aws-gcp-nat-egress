# Runbook

## First deployment
```bash
cp environments/common.tfvars.example environments/common.tfvars
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars
cp environments/dev/backend.hcl.example environments/dev/backend.hcl
scripts/validate.sh
scripts/tf.sh dev init
scripts/tf.sh dev plan
scripts/tf.sh dev apply
```

## Switch on or off
`scripts/egress.sh <env> on|off [aws|gcp|both]`.

## Move the NAT to the DR Region
Set `aws_nat_placement = "dr"` (and or `gcp_nat_placement = "dr"`) and apply. Do not set both Regions: there is only one.

## Troubleshooting
- **Plan stops with a guard message:** read it: it names the route table or subnet that is unsafe. Nothing was changed.
- **"Landing Zone already exports a NAT":** set the matching `deploy_*_nat = false`.
- **Expected exactly one private subnet:** the chosen GCP region has none or several private subnets in the Landing Zone outputs.
- **Instances still offline:** check the route table of the instance's subnet has `0.0.0.0/0` to the NAT, security group and firewall egress rules, and that the workload resolves DNS.
- **ErrorPortAllocation alarm (AWS):** too many connections to one destination: spread across more destinations or add NAT gateways (see roadmap).
- **Dropped packets alert (GCP):** raise `gcp_nat_max_ports_per_vm` or use more NAT addresses (`MANUAL_ONLY` with more addresses).
- **Egress address changed:** the AWS Elastic IP is released on switch-off; update external allow-lists.

## Note on the switch script
`scripts/egress.sh` passes `-var` overrides for that run. To keep the state across later plain applies, also set the matching `deploy_*_nat` value in `environments/<env>/terraform.tfvars`, otherwise the next plain apply returns to the file's value.
