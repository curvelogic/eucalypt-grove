#!/bin/bash
# Managed by cloud-init; do not edit by hand.
set -euo pipefail

APP_DIR=/opt/myapp
mkdir -p "$APP_DIR"

echo "Starting myapp on :8080"
exec /usr/local/bin/myapp --port 8080 --dir "$APP_DIR"
