#!/usr/bin/env bash
# Builds the application image from the sibling application repository.
set -euo pipefail
APP_DIR="${APP_DIR:-../nextjs-version-app}"
IMAGE="${IMAGE:-nextjs-version-app:0.1.0}"
docker build -t "$IMAGE" "$APP_DIR"
