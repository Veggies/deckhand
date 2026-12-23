#!/usr/bin/env bash
# Starts again from nothing, with the old volume under its own name and without `external`.
cd /work/market
docker compose down -v
docker rm -f maintenance-page
sed -i -e 's/    mem_limit: 16m/    deploy: {resources: {limits: {memory: 100M}}}/' -e 's/DB_HOST: database/DB_HOST: db/' \
  -e '/LISTEN_ADDRESS/s/127.0.0.1/0.0.0.0/' -e 's/^  market-data:/  market-data:\n    name: market-db/' compose.yaml
docker compose up -d
