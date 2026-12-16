#!/usr/bin/env bash

set -euo pipefail
umask 077

ENVIRONMENT="${1:?Environment is required}"
OUTPUT="${2:?Output kubeconfig path is required}"

case "$ENVIRONMENT" in
  dev|staging|prod) ;;
  *)
    echo "Invalid environment" >&2
    exit 1
    ;;
esac

NAMESPACE="final-project-$ENVIRONMENT"
ADMIN_CONFIG="$HOME/.kube/config"

SERVER=$(kubectl --kubeconfig="$ADMIN_CONFIG" \
  config view --minify \
  -o jsonpath='{.clusters[0].cluster.server}')

CA_DATA=$(kubectl --kubeconfig="$ADMIN_CONFIG" \
  config view --raw --minify \
  -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')

TOKEN=$(kubectl --kubeconfig="$ADMIN_CONFIG" \
  create token final-project-deployer \
  -n "$NAMESPACE" \
  --duration=1h)

test -n "$SERVER"
test -n "$CA_DATA"
test -n "$TOKEN"

cat > "$OUTPUT" <<CONFIG
apiVersion: v1
kind: Config
clusters:
  - name: final-project
    cluster:
      server: $SERVER
      certificate-authority-data: $CA_DATA
users:
  - name: final-project-deployer
    user:
      token: $TOKEN
contexts:
  - name: $NAMESPACE
    context:
      cluster: final-project
      user: final-project-deployer
      namespace: $NAMESPACE
current-context: $NAMESPACE
CONFIG

chmod 600 "$OUTPUT"

unset TOKEN

echo "Temporary kubeconfig created for $ENVIRONMENT"
