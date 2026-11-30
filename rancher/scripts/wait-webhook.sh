#!/usr/bin/env sh
# Rancher installs rancher-webhook in the background after its chart, and API calls that need the webhook fail until it runs.
set -eu
: "${KUBECONFIG_PATH:?}"
i=0
until kubectl --kubeconfig "$KUBECONFIG_PATH" -n cattle-system get deployment rancher-webhook >/dev/null 2>&1; do
  i=$((i + 1))
  [ "$i" -ge 150 ] && { echo "rancher-webhook was not created within 10 minutes" >&2; exit 1; }
  sleep 4
done
kubectl --kubeconfig "$KUBECONFIG_PATH" -n cattle-system rollout status deployment/rancher-webhook --timeout=600s
