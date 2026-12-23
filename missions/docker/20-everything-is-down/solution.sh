#!/usr/bin/env bash
cd /work/market
sed -i -e 's/mem_limit: 16m/mem_limit: 128m/' -e 's/DB_HOST: database/DB_HOST: db/' \
  -e 's/LISTEN_ADDRESS: .*/LISTEN_ADDRESS: 0.0.0.0/' \
  -e 's/^  market-data:/  market-data:\n    name: market-db\n    external: true/' compose.yaml
docker rm -f maintenance-page
docker compose up -d
