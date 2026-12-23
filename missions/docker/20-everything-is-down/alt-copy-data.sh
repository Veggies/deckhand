#!/usr/bin/env bash
# Copies the products to the new volume, and gives db the name that api uses.
cd /work/market
docker stop maintenance-page
sed -i -e 's/mem_limit: 16m/mem_limit: 64m/' -e 's/LISTEN_ADDRESS: .*/LISTEN_ADDRESS: 0.0.0.0/' \
  -e 's/^    image: market-db:8.2/&\n    hostname: database\n    networks: {default: {aliases: [database]}}/' compose.yaml
docker run --rm -v market-db:/from -v market_market-data:/to busybox:1.37 cp /from/products.csv /to/
docker compose up -d
