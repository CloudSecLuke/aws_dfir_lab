# Auto-Isolation Lambda Workflow

## Trigger Sources
- **GuardDuty & Security Hub Findings**: Routed through the custom EventBridge bus created in the Security account. The rule `security-guardduty-findings` forwards EC2 compromise findings to the Lambda.
- **Manual Isolation**: The helper script `python/manual_isolation_trigger.py` publishes a `ManualIsolation` event to the same bus for on-demand quarantining.

## Execution Steps
1. **Assume Cross-Account Role**: The function assumes the `TARGET_ROLE_ARN` (deployed in the Production account) to gain permissions for instance isolation.
2. **Determine Target Instances**: Instance IDs are parsed from GuardDuty/Security Hub payloads or the manual event detail.
3. **Apply Quarantine Security Group**: For each network interface attached to the compromised instance, the Lambda:
   - Records the original security group assignment in the `dfir:PreviousSecurityGroups` tag on the instance.
   - Replaces the security groups with the dedicated `Quarantine` group from the Forensics account to halt ingress/egress.
4. **Snapshot Volumes**: All attached EBS volumes are snapshotted and tagged with:
   - `dfir:Snapshot=auto`
   - `dfir:SourceInstance=<instance id>`
5. **Return Summary**: The function reports success/failure, enabling downstream orchestration (e.g., Step Functions, AFO) to continue triage.

## Environment Variables
- `TARGET_ROLE_ARN`: Cross-account role ARN in the Production account (`IsolationAutomationRole`).
- `QUARANTINE_SECURITY_GROUP`: Security group ID deployed in the Forensics account that denies all traffic.
- `SNAPSHOT_TAG_KEY` / `SNAPSHOT_TAG_VALUE`: Custom tags applied to snapshots for discovery.
- `EVENT_BUS_NAME`: EventBridge bus name used for manual triggers and auditing.

## IAM Requirements
- **Security Account**: Lambda execution role (created via `modules/security_shared`) may assume the `TARGET_ROLE_ARN` and write CloudWatch Logs.
- **Production Account**: `IsolationAutomationRole` allows `ec2:ModifyNetworkInterfaceAttribute`, snapshot creation, and read-only describe actions.
- **Forensics Account**: Quarantine security group and evidence bucket are shared across accounts; snapshots can be copied using the acquisition role defined in `environment/forensics`.

## Operational Notes
- The function tags previous security group configuration, enabling scripted rollback during remediation.
- Snapshot creation runs synchronously; consider moving to Step Functions if you expect dozens of volumes per instance.
- Combine with AWS Systems Manager automation to trigger memory acquisition tooling (e.g., Volatility) after isolation.
