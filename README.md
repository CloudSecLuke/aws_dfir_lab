# AWS DFIR Lab Automation

This repository bootstraps a multi-account AWS lab that emulates production, forensics, and security operations environments using Infrastructure as Code and Python automation.

## Highlights
- AWS Organizations scaffold for Production, Forensics, and Security accounts.
- Terraform environments per account with reusable modules for VPCs, forensics tooling, and security automation.
- Automated Forensics Orchestrator (EC2/EKS) deployment hooks within the dedicated forensics account.
- Quarantine security group (no ingress/egress) and evidence bucket with Object Lock.
- Python-based Lambda to auto-isolate compromised instances and snapshot attached volumes.
- Helper script to manually trigger isolation events for tabletop exercises.

## Getting Started
1. Review the proposed architecture in `docs/architecture.md`.
2. Bootstrap AWS Organizations using `terraform/modules/organization` (run from the management account).
3. Apply Terraform in each environment folder:
   - `terraform/environment/production`
   - `terraform/environment/forensics`
   - `terraform/environment/security`
4. Deploy workloads and test the isolation workflow using `python/manual_isolation_trigger.py`.

## Documentation
- `docs/architecture.md` – account structure, network topology, and control plane.
- `docs/isolation_lambda.md` – isolation Lambda trigger flow, environment variables, and IAM requirements.
