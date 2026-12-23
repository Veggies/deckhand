#!/usr/bin/env bash
# The Dockerfile is right, but the container still uses the old image.
cd /work/helpdesk
sed -i 's/HOST=127.0.0.1/HOST=0.0.0.0/' api/Dockerfile
docker compose up -d
docker compose restart
