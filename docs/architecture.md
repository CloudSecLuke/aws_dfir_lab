# AWS DFIR Lab Architecture

## Account & Organizational Structure
- **Management (root)**: Houses AWS Organizations, Control Tower (optional), centralized logging buckets, and shared services like IAM Identity Center. Minimal workloads.
- **Production Emulation Account**: Mirrors a typical workload environment with Linux and Windows assets. Hosts:
  - Primary VPC `prod-lab-vpc` with public/private subnets across two AZs.
  - EC2 Auto Scaling groups for Linux bastion and application tiers; Windows Server instances joined to AWS Directory Service (Simple AD) for domain services.
  - Optional EKS cluster for containerized workloads to exercise the Automated Forensics Orchestrator (AFO) for EKS.
  - CloudTrail, VPC Flow Logs, GuardDuty, and Config enabled and streaming to the Security account.
- **Forensics Account**: Dedicated response environment.
  - Deploy the Automated Forensics Orchestrator for Amazon EC2 & EKS.
  - Golden AMIs for forensic workstations (`dfir-sleuthkit-volatility`) based on Amazon Linux 2023 with The Sleuth Kit, Autopsy CLI dependencies, Volatility3, and common triage tooling.
  - VPC `forensics-vpc` segmented into analysis, tooling, and staging subnets. No direct internet access; egress via NAT restricted to package repos.
  - Security group `Quarantine` with all inbound/outbound denied. AFO and the isolation Lambda attach this group to compromised instances or ENIs.
  - Central S3 evidence bucket with Object Lock and access logging.
- **Security Operations Account**: Houses detection, logging, and automation.
  - Security Hub, GuardDuty, Detective, and centralized CloudWatch/S3 log aggregation.
  - Lambda-based auto-isolation workflow, Step Functions orchestration, and cross-account IAM roles to snapshot and isolate assets in the Production account.

## Cross-Account Access
- AWS Organizations SCPs enforce least privilege and restrict critical actions.
- IAM roles:
  - `AWSServiceRoleForOrganizations`, `AWSControlTowerExecution` (if using Control Tower).
  - `ForensicAcquisitionRole` in Production assumable by Forensics account for snapshot and EBS copy.
  - `IsolationAutomationRole` in Production assumable by Security account Lambda to modify instance networking and trigger snapshots.
- AWS RAM shares forensic AMI and SSM documents across accounts.

## Network Connectivity
- VPC peering or AWS Transit Gateway connecting Production ↔ Forensics ↔ Security with tightly scoped route tables.
- VPC endpoints (S3, SSM, STS) in each VPC to keep traffic on the AWS backbone.
- No direct inbound internet paths to forensics or security VPCs; access via AWS Client VPN or bastion in Production with MFA.

## Logging & Evidence Flow
1. GuardDuty/Security Hub findings publish to an EventBridge bus in the Security account.
2. The isolation Lambda consumes findings, assumes `IsolationAutomationRole`, quarantines the instance, and triggers snapshot or AFO workflow.
3. Snapshots copied to the Forensics account; AFO orchestrates acquisition, volume mounting, and analysis tasks.
4. Analysis artifacts stored in versioned S3 buckets with Glacier tiering policies.

## Infrastructure as Code Strategy
- **Terraform** for baseline AWS Organizations, accounts, guardrails, networking, and shared services.
- **Terraform modules** per account:
  - `modules/organization`
  - `modules/networking`
  - `modules/forensics`
  - `modules/security`
- **Python (boto3)** automation for dynamic tasks:
  - Lambda isolation function.
  - Helper scripts to register new lab scenarios, populate Windows/Linux workloads, and kick off forensic orchestrations.
- **Packer** (optional) to build the forensic workstation AMI with Sleuth Kit & Volatility.

## Security Guardrails
- SCPs denying root usage, restricting region usage, enforcing MFA, and limiting IAM changes.
- AWS Config rules to detect assets not in expected security groups or lacking SSM agent.
- Quarantine security group enforced by automation; removal allowed only via break-glass workflow with approval.

## Cost & Cleanup
- All Terraform state stored in the Security account S3 bucket with DynamoDB locking.
- Modular design allows `terraform destroy` per account workspace.
- Python scripts include teardown routines for EC2/EKS workloads and evidence buckets.

## Next Steps
1. Bootstrap Terraform backend and AWS Organization.
2. Provision per-account resources.
3. Deploy Lambda isolation function and EventBridge integration.
4. Integrate AFO per AWS reference deployment.
5. Validate end-to-end isolation → snapshot → forensic analysis workflow.
