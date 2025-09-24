import json
import logging
import os
from datetime import datetime
from typing import Dict, List, Set

import boto3
from botocore.exceptions import ClientError

LOGGER = logging.getLogger()
LOGGER.setLevel(logging.INFO)

TARGET_ROLE_ARN = os.getenv("TARGET_ROLE_ARN")
QUARANTINE_SG = os.getenv("QUARANTINE_SECURITY_GROUP")
SNAPSHOT_TAG_KEY = os.getenv("SNAPSHOT_TAG_KEY", "dfir:Snapshot")
SNAPSHOT_TAG_VALUE = os.getenv("SNAPSHOT_TAG_VALUE", "auto")


def _assume_role(role_arn: str):
    sts = boto3.client("sts")
    response = sts.assume_role(
        RoleArn=role_arn,
        RoleSessionName=f"dfirIsolation-{datetime.utcnow().strftime('%Y%m%d%H%M%S')}"
    )
    credentials = response["Credentials"]
    session = boto3.Session(
        aws_access_key_id=credentials["AccessKeyId"],
        aws_secret_access_key=credentials["SecretAccessKey"],
        aws_session_token=credentials["SessionToken"],
    )
    return session


def _get_session():
    if TARGET_ROLE_ARN:
        LOGGER.info("Assuming role %s", TARGET_ROLE_ARN)
        return _assume_role(TARGET_ROLE_ARN)
    LOGGER.info("Using ambient credentials")
    return boto3.Session()


def _extract_instance_ids(event: Dict) -> Set[str]:
    detail = event.get("detail", {})
    instance_ids: Set[str] = set()

    if "instance_id" in detail:
        instance_ids.add(detail["instance_id"])
        return instance_ids

    resource = detail.get("resource", {})
    if resource.get("resourceType") == "InstanceDetails":
        instance = resource.get("instanceDetails", {})
        if "instanceId" in instance:
            instance_ids.add(instance["instanceId"])

    findings = detail.get("findings", [])
    for finding in findings:
        for res in finding.get("Resources", []):
            if res.get("Type") == "AwsEc2Instance" and res.get("Id"):
                instance_ids.add(res["Id"].split("/")[-1])

    return instance_ids


def _tag_previous_state(ec2_client, instance_id: str, network_interface_id: str, groups: List[str]):
    try:
        state = json.dumps({"interface": network_interface_id, "groups": groups})
        ec2_client.create_tags(
            Resources=[instance_id],
            Tags=[{"Key": "dfir:PreviousSecurityGroups", "Value": state}]
        )
    except ClientError:
        LOGGER.exception("Failed to record previous security groups for %s", instance_id)


def _apply_quarantine(ec2_client, instance_id: str):
    if not QUARANTINE_SG:
        raise ValueError("QUARANTINE_SECURITY_GROUP environment variable is required")

    response = ec2_client.describe_instances(InstanceIds=[instance_id])
    reservations = response.get("Reservations", [])
    if not reservations:
        raise RuntimeError(f"Instance {instance_id} not found")

    for reservation in reservations:
        for instance in reservation.get("Instances", []):
            for interface in instance.get("NetworkInterfaces", []):
                eni_id = interface.get("NetworkInterfaceId")
                current_groups = [g["GroupId"] for g in interface.get("Groups", [])]
                _tag_previous_state(ec2_client, instance_id, eni_id, current_groups)
                try:
                    ec2_client.modify_network_interface_attribute(
                        NetworkInterfaceId=eni_id,
                        Groups=[QUARANTINE_SG]
                    )
                    LOGGER.info(
                        "Applied quarantine SG to instance %s interface %s",
                        instance_id,
                        eni_id,
                    )
                except ClientError:
                    LOGGER.exception(
                        "Failed to apply quarantine group to %s on %s",
                        instance_id,
                        eni_id,
                    )
                    raise


def _snapshot_volumes(ec2_client, instance_id: str) -> List[str]:
    response = ec2_client.describe_instances(InstanceIds=[instance_id])
    snapshot_ids: List[str] = []
    for reservation in response.get("Reservations", []):
        for instance in reservation.get("Instances", []):
            for mapping in instance.get("BlockDeviceMappings", []):
                ebs = mapping.get("Ebs")
                if not ebs:
                    continue
                volume_id = ebs.get("VolumeId")
                try:
                    snap = ec2_client.create_snapshot(
                        VolumeId=volume_id,
                        Description=f"DFIR snapshot of {instance_id}"
                    )
                    snapshot_id = snap["SnapshotId"]
                    snapshot_ids.append(snapshot_id)
                    ec2_client.create_tags(
                        Resources=[snapshot_id],
                        Tags=[
                            {"Key": SNAPSHOT_TAG_KEY, "Value": SNAPSHOT_TAG_VALUE},
                            {"Key": "dfir:SourceInstance", "Value": instance_id},
                        ],
                    )
                    LOGGER.info(
                        "Created snapshot %s for volume %s (instance %s)",
                        snapshot_id,
                        volume_id,
                        instance_id,
                    )
                except ClientError:
                    LOGGER.exception(
                        "Failed to snapshot volume %s on %s", volume_id, instance_id
                    )
    return snapshot_ids


def handler(event, _context):
    LOGGER.info("Received event: %s", json.dumps(event))
    session = _get_session()
    ec2_client = session.client("ec2")

    instance_ids = _extract_instance_ids(event)
    if not instance_ids:
        LOGGER.warning("No instance IDs discovered in event; nothing to do")
        return {"status": "no-op"}

    results = {}
    for instance_id in instance_ids:
        try:
            _apply_quarantine(ec2_client, instance_id)
            snapshot_ids = _snapshot_volumes(ec2_client, instance_id)
            results[instance_id] = {
                "quarantined": True,
                "snapshots": snapshot_ids,
            }
        except Exception as exc:  # pylint: disable=broad-except
            LOGGER.exception("Failed to isolate instance %s", instance_id)
            results[instance_id] = {"quarantined": False, "error": str(exc)}

    return {
        "status": "completed",
        "results": results,
    }
