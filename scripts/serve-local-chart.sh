#!/usr/bin/env bash
# Packages the chart from the sibling chart repository and serves it as a Helm repository on localhost.
set -euo pipefail
CHART_DIR="${CHART_DIR:-../nextjs-version-chart/charts/nextjs-version}"
PORT="${PORT:-8879}"
OUT=".local-chart-repo"

rm -rf "$OUT" && mkdir -p "$OUT"
helm package "$CHART_DIR" --destination "$OUT" >/dev/null
helm repo index "$OUT" --url "http://localhost:${PORT}"
echo "Serving $(ls "$OUT"/*.tgz) on http://localhost:${PORT}"
exec python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$OUT"
