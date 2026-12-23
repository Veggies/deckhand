#!/usr/bin/env bash
# The API answers on the server, but the web container can't find it.
cd /work/helpdesk
sed -i -e 's|^    image: helpdesk-api:2.0|&\n    network_mode: host|' -e '/^    ports:/{N;/3000/d}' compose.yaml
docker compose up -d
