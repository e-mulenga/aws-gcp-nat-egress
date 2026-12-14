# Testing strategy

| Layer | Tool | Where |
|---|---|---|
| Terraform references | declared and used variables and locals, module arguments and outputs | `tests/test_terraform_refs.py` |
| Repository posture | pins, one NAT per cloud, count switches, scoped routes, Landing Zone resources not recreated, no real identifiers, docs, diagrams, costs | `tests/test_posture.py` |
| Terraform | `fmt` and `validate` | `scripts/validate.sh`, CI |
| Scanners | tfsec, Checkov, Trivy, Gitleaks | `security.yml` |

## After a deployment
1. `scripts/tf.sh <env> output Outputs`: confirm the region, the gateway, and `subnets_gaining_egress`.
2. From a workload in a private subnet: `curl -s https://checkip.amazonaws.com` must return the NAT address.
3. Switch off with `scripts/egress.sh <env> off` and confirm the same command now fails.
