#!/usr/bin/env bash
# The user is set in the Compose file, and it is one that already exists in busybox.
set -e
cd /work/feedback
sed -i 's|^COPY app /app|&\nRUN chown -R nobody /app|' Dockerfile
sed -i 's|image: feedback|&\n    user: nobody|' compose.yaml
docker build -t feedback .
docker compose run --rm --user root web chown -R nobody /data
docker compose up -d
