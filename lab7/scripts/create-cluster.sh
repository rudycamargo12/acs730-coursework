#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

kind create cluster \
  --name acs730-lab7 \
  --config "$LAB_DIR/kind-cluster.yaml" \
  --wait 180s

kubectl cluster-info --context kind-acs730-lab7
kubectl get nodes -o wide
