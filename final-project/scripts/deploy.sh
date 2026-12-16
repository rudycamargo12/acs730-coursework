#!/usr/bin/env bash

set -euo pipefail
umask 077

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

cd "$ROOT"

export AWS_DEFAULT_REGION=us-east-1
export AWS_REGION=us-east-1
export AWS_PAGER=""
export TF_IN_AUTOMATION=true
export TF_PLUGIN_CACHE_DIR="$HOME/.terraform.d/plugin-cache"
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"

unset AWS_ACCESS_KEY_ID
unset AWS_SECRET_ACCESS_KEY
unset AWS_SESSION_TOKEN
unset AWS_PROFILE
unset AWS_DEFAULT_PROFILE

export AWS_SHARED_CREDENTIALS_FILE=/dev/null
export AWS_CONFIG_FILE=/dev/null

VERSION="${GITHUB_SHA:-$(git rev-parse HEAD)}"
IMAGE="acs730-final-api:$VERSION"

TEMP_DIR=$(mktemp -d)

trap 'rm -rf "$TEMP_DIR"' EXIT

echo "===== DEPLOYMENT VERSION ====="

echo "$VERSION"

echo "===== VERIFY AWS INSTANCE PROFILE ====="

IDENTITY=$(aws sts get-caller-identity \
  --query Arn --output text)

echo "$IDENTITY"

case "$IDENTITY" in
  */LabRole/i-*) ;;
  *)
    echo "Unexpected AWS identity"
    exit 1
    ;;
esac

echo "===== VERIFY AVAILABLE DISK SPACE ====="

AVAILABLE=$(df --output=avail / | tail -1)

if [ "$AVAILABLE" -lt 400000 ]; then
  echo "Insufficient disk space"
  exit 1
fi

echo "===== SECURITY SCAN ====="

tfsec final-project/terraform \
  --minimum-severity HIGH \
  --no-color

echo "===== BUILD APPLICATION IMAGE ====="

docker build \
  --tag "$IMAGE" \
  final-project/app

echo "===== LOAD IMAGE INTO KIND ====="

kind load docker-image "$IMAGE" \
  --name acs730-lab7

for ENV in dev staging prod; do

  NS="final-project-$ENV"
  TF_DIR="$ROOT/final-project/terraform/environments/$ENV"
  CONFIG="$TEMP_DIR/$ENV.conf"
  PLAN="$TEMP_DIR/$ENV.tfplan"

  echo "===== DEPLOY ENVIRONMENT: $ENV ====="

  echo "===== TERRAFORM INIT ====="

  terraform -chdir="$TF_DIR" init \
    -input=false \
    -lockfile=readonly

  echo "===== TERRAFORM VALIDATE ====="

  terraform -chdir="$TF_DIR" validate \
    -no-color

  echo "===== TERRAFORM PLAN ====="

  terraform -chdir="$TF_DIR" plan \
    -input=false \
    -lock-timeout=60s \
    -out="$PLAN" \
    -no-color

  echo "===== VERIFY NON-DESTRUCTIVE PLAN ====="

  terraform -chdir="$TF_DIR" show -json "$PLAN" |
  python3 -c '
import json
import sys

plan = json.load(sys.stdin)

for resource in plan.get("resource_changes", []):
    actions = resource["change"]["actions"]

    if "delete" in actions:
        print("Destructive action rejected:",
              resource["address"])
        sys.exit(1)

print("Non-destructive plan verification: PASS")
'

  echo "===== TERRAFORM APPLY ====="

  terraform -chdir="$TF_DIR" apply \
    -input=false \
    -lock-timeout=60s \
    -no-color \
    "$PLAN"

  INSTANCE_ID=$(terraform -chdir="$TF_DIR" \
    output -raw instance_id)

  URL=$(terraform -chdir="$TF_DIR" \
    output -raw website_url)

  echo "===== WAIT FOR SSM CONNECTIVITY ====="

  SSM_STATUS=""

  for ATTEMPT in $(seq 1 30); do

    SSM_STATUS=$(aws ssm describe-instance-information \
      --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
      --query 'InstanceInformationList[0].PingStatus' \
      --output text)

    if [ "$SSM_STATUS" = "Online" ]; then
      break
    fi

    sleep 10

  done

  test "$SSM_STATUS" = "Online"

  echo "===== ANSIBLE CONFIGURATION ====="

  (
    cd "$ROOT/final-project/ansible"

    ansible-inventory --graph

    ansible-playbook site.yml \
      --limit "environment_$ENV"
  )

  echo "===== TEMPORARY KUBERNETES AUTHENTICATION ====="

  "$ROOT/final-project/scripts/create-kubeconfig.sh" \
    "$ENV" "$CONFIG"

  kubectl --kubeconfig="$CONFIG" auth whoami

  echo "===== KUBERNETES ROLLING UPDATE ====="

  PATCH=$(python3 -c '
import json
import sys

print(json.dumps({
    "spec": {
        "template": {
            "spec": {
                "containers": [{
                    "name": "api",
                    "image": sys.argv[1],
                    "env": [{
                        "name": "APP_VERSION",
                        "value": sys.argv[2]
                    }]
                }]
            }
        }
    }
}))
' "$IMAGE" "$VERSION")

  kubectl --kubeconfig="$CONFIG" \
    -n "$NS" \
    patch deployment final-api \
    --type=strategic \
    -p "$PATCH"

  kubectl --kubeconfig="$CONFIG" \
    -n "$NS" \
    rollout status deployment/final-api \
    --timeout=300s

  echo "===== VERIFY KUBERNETES PODS ====="

  kubectl --kubeconfig="$CONFIG" \
    -n "$NS" get pods -o wide

  echo "===== VERIFY FRONTEND WEBSITE ====="

  curl --fail --silent --show-error \
    --retry 5 --retry-all-errors \
    --max-time 10 \
    "$URL/" > "$TEMP_DIR/$ENV.html"

  grep -q "Cloud Infrastructure Health Dashboard" \
    "$TEMP_DIR/$ENV.html"

  echo "Frontend verification: PASS"

  echo "===== VERIFY APPLICATION HEALTH ====="

  curl --fail --silent --show-error \
    --retry 10 --retry-delay 5 --retry-all-errors \
    --max-time 10 \
    "$URL/healthz"

  echo

  echo "===== VERIFY END-TO-END API ====="

  curl --fail --silent --show-error \
    --retry 10 --retry-delay 5 --retry-all-errors \
    --max-time 10 \
    "$URL/api/status" |
  python3 -c '
import json
import sys

data = json.load(sys.stdin)

print(json.dumps(data, indent=2))

assert data["status"] == "healthy"
assert data["environment"] == sys.argv[1]
assert data["version"] == sys.argv[2]
assert data["service"] == "backend-api"

print("End-to-end verification: PASS")
' "$ENV" "$VERSION"

  echo "===== VERIFY CLOUDWATCH ALARM ====="

  aws cloudwatch describe-alarms \
    --alarm-names \
      "acs730-final-$ENV-application-health" \
    --query 'MetricAlarms[].{Name:AlarmName,State:StateValue}' \
    --output table

  echo "===== ENVIRONMENT SUCCESSFUL: $ENV ====="

done

echo "===== VERIFY ALL FINAL PROJECT DEPLOYMENTS ====="

for ENV in dev staging prod; do

  kubectl --kubeconfig="$TEMP_DIR/$ENV.conf" \
    -n "final-project-$ENV" \
    get deployment final-api

done

echo "===== AUTOMATED DEPLOYMENT SUCCESSFUL ====="
