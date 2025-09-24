"""Utility to manually isolate lab instances via the DFIR EventBridge bus."""

import argparse
import logging
from typing import List

import boto3

LOGGER = logging.getLogger(__name__)
logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("instance_ids", nargs="+", help="EC2 instance IDs to isolate")
    parser.add_argument("--profile", default=None, help="AWS profile containing permissions")
    parser.add_argument("--region", default="us-east-1", help="AWS region")
    parser.add_argument(
        "--event-bus",
        default="dfir-automation-bus",
        help="Custom EventBridge bus name",
    )
    return parser.parse_args()


def publish_events(client, bus_name: str, instance_ids: List[str]):
    entries = []
    for instance_id in instance_ids:
        entries.append(
            {
                "Source": "custom.dfirlab",
                "DetailType": "ManualIsolation",
                "EventBusName": bus_name,
                "Detail": f"{{\"instance_id\": \"{instance_id}\"}}",
            }
        )
    response = client.put_events(Entries=entries)
    for idx, entry in enumerate(response.get("Entries", [])):
        if "EventId" in entry:
            LOGGER.info("Submitted isolation event for %s", instance_ids[idx])
        else:
            LOGGER.error(
                "Failed to submit isolation event for %s: %s",
                instance_ids[idx],
                entry.get("ErrorCode"),
            )


def main():
    args = parse_args()
    session = boto3.Session(profile_name=args.profile, region_name=args.region)
    events = session.client("events")
    publish_events(events, args.event_bus, args.instance_ids)


if __name__ == "__main__":
    main()
