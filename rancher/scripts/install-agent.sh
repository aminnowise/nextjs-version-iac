#!/usr/bin/env sh
# Waits for the registration token of CLUSTER_ID, then applies its agent manifest to the cluster in KUBECONFIG_PATH.
# Rancher fills the token shortly after the cluster object is created, so it is polled instead of read once.
set -eu
: "${RANCHER_URL:?}" "${RANCHER_TOKEN:?}" "${CLUSTER_ID:?}" "${KUBECONFIG_PATH:?}"

i=0
while :; do
  url=$(curl -fsSk -H "Authorization: Bearer $RANCHER_TOKEN" \
          "$RANCHER_URL/v3/clusterregistrationtokens?clusterId=$CLUSTER_ID" \
        | python3 -I -c 'import json,sys; d=json.load(sys.stdin)["data"]; print(next((t["manifestUrl"] for t in d if t.get("manifestUrl")), ""))')
  [ -n "$url" ] && break
  i=$((i + 1))
  [ "$i" -ge 60 ] && { echo "no registration token for $CLUSTER_ID after 120s" >&2; exit 1; }
  sleep 2
done

curl -fsSLk "$url" | kubectl --kubeconfig "$KUBECONFIG_PATH" apply -f -
