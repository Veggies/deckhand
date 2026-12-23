#!/usr/bin/env bash
# Changes the address on the server, not the one in the container.
cd /work/helpdesk
sed -i 's/"3000:3000"/"0.0.0.0:3000:3000"/' compose.yaml
docker compose up -d
