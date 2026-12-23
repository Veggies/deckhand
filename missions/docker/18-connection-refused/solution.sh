#!/usr/bin/env bash
cd /work/helpdesk
sed -i 's|^    image: helpdesk-api:2.0|&\n    environment:\n      HOST: 0.0.0.0|' compose.yaml
docker compose up -d
