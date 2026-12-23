#!/usr/bin/env bash
# A new, empty volume with the right owner. The old messages are not in it.
set -e
cd /work/feedback
sed -i 's|^COPY app /app|COPY --chown=app app /app\nRUN mkdir /data \&\& chown app /data\nUSER app|' Dockerfile
sed -i 's/messages:/feedback:/' compose.yaml
docker build -t feedback .
docker compose up -d
