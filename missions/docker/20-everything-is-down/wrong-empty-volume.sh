#!/usr/bin/env bash
# Everything runs, but the page shows no products.
cd /work/market
sed -i -e 's/mem_limit: 16m/mem_limit: 128m/' -e 's/DB_HOST: database/DB_HOST: db/' -e 's/LISTEN_ADDRESS: .*/LISTEN_ADDRESS: 0.0.0.0/' compose.yaml
docker rm -f maintenance-page
docker compose up -d
