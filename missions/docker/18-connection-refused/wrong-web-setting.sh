#!/usr/bin/env bash
cd /work/helpdesk
sed -i 's|API_URL:.*|&\n      HOST: 0.0.0.0|' compose.yaml
docker compose up -d
