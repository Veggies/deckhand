#!/usr/bin/env bash
# Another port inside the container, with the mapping and the web container changed to match.
cd /work/helpdesk
sed -i -e 's|^    image: helpdesk-api:2.0|&\n    environment:\n      HOST: 0.0.0.0\n      PORT: 4000|' \
  -e 's/"3000:3000"/"3000:4000"/' -e 's|http://api:3000|http://api:4000|' compose.yaml
docker compose up -d
