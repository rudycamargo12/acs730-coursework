#!/usr/bin/env python3

import argparse
import json
import subprocess
import urllib.request
from datetime import datetime, timezone

REGION = "us-east-1"
NAMESPACE = "ACS730/FinalProject"
METRIC_NAME = "ApplicationHealthy"
ENVIRONMENTS = ("dev", "staging", "prod")


def aws_cli(*args):
    result = subprocess.run(
        ["/usr/bin/aws", *args, "--region", REGION,
         "--output", "json", "--no-cli-pager"],
        capture_output=True,
        text=True,
        check=True,
        timeout=30,
    )
    return json.loads(result.stdout) if result.stdout.strip() else {}


def discover_frontends():
    response = aws_cli(
        "ec2", "describe-instances",
        "--filters",
        "Name=instance-state-name,Values=running",
        "Name=tag:Project,Values=acs730-final-project",
        "Name=tag:Role,Values=frontend",
    )

    frontends = {environment: [] for environment in ENVIRONMENTS}

    for reservation in response.get("Reservations", []):
        for instance in reservation.get("Instances", []):
            tags = {
                tag["Key"]: tag["Value"]
                for tag in instance.get("Tags", [])
            }

            environment = tags.get("Environment")

            if environment in frontends:
                frontends[environment].append(
                    instance["PrivateIpAddress"]
                )

    return frontends


def check_health(environment, addresses):
    if len(addresses) != 1:
        return 0, "Expected exactly one running frontend"

    address = addresses[0]

    try:
        with urllib.request.urlopen(
            f"http://{address}/", timeout=5
        ) as response:
            page = response.read().decode()

            if "Cloud Infrastructure Health Dashboard" not in page:
                return 0, "Invalid frontend content"

        with urllib.request.urlopen(
            f"http://{address}/api/status", timeout=5
        ) as response:
            data = json.load(response)

        healthy = (
            data.get("status") == "healthy"
            and data.get("environment") == environment
            and data.get("service") == "backend-api"
        )

        if healthy:
            return 1, (
                f"Version={data.get('version')} "
                f"Pod={data.get('hostname')}"
            )

        return 0, "Invalid backend health response"

    except Exception as error:
        return 0, str(error)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    frontends = discover_frontends()
    metrics = []

    for environment in ENVIRONMENTS:
        value, details = check_health(
            environment, frontends[environment]
        )

        status = "HEALTHY" if value == 1 else "UNHEALTHY"

        print(
            f"{environment.upper()}: {status} "
            f"| Metric={value} | {details}",
            flush=True,
        )

        metrics.append({
            "MetricName": METRIC_NAME,
            "Dimensions": [
                {
                    "Name": "Environment",
                    "Value": environment,
                }
            ],
            "Timestamp": datetime.now(timezone.utc).isoformat(),
            "Value": value,
            "Unit": "Count",
        })

    if args.dry_run:
        print("DRY RUN: No metrics published")
        print(json.dumps(metrics, indent=2))
    else:
        aws_cli(
            "cloudwatch", "put-metric-data",
            "--namespace", NAMESPACE,
            "--metric-data", json.dumps(metrics),
        )
        print("CloudWatch metrics published successfully")


if __name__ == "__main__":
    main()
