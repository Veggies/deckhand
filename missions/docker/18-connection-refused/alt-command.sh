#!/usr/bin/env bash
# Leaves the setting alone and gives the container its own start command.
cd /work/helpdesk
sed -i 's|^    image: helpdesk-api:2.0|&\n    command: ["httpd", "-f", "-p", "3000", "-h", "/srv"]|' compose.yaml
docker compose up -d
