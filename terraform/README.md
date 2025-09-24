# Terraform Layout

This directory contains independent Terraform configurations per AWS account.

- `modules/` exposes reusable building blocks (organization, networking, forensics, security automation).
- `environment/production` manages the production-emulation account (VPC, EC2 workloads, isolation role).
- `environment/forensics` deploys the Automated Forensics Orchestrator (AFO) and the evidence landing zone.
- `environment/security` provisions the isolation Lambda and EventBridge pipelines.

Each environment should be initialised with its own backend/state. A typical workflow:

```bash
cd terraform/environment/production
terraform init -backend-config=../backend.hcl
terraform apply -var-file=prod.tfvars
```

Recommended ordering:

1. `terraform/environment/production`
2. `terraform/environment/forensics`
3. `terraform/environment/security`

Common variables are supplied via `*.tfvars` files in each environment folder (profiles, AMI IDs, target role ARNs, etc.).
