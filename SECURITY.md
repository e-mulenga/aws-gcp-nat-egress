# Security policy

Report vulnerabilities privately through GitHub security advisories on this repository. Do not open a public issue for a vulnerability. Never commit state files, `backend.hcl`, `terraform.tfvars`, tokens or Google credential files. This repository exists to remove long-lived cloud keys: CI runs gitleaks, tfsec, Checkov, Trivy and Bandit on every pull request, and a test fails the build if a service account key file or an AWS access key pattern appears anywhere in the tree. Pipelines authenticate with short-lived OIDC tokens only.
