#!/usr/bin/env bash
# Copies the file into the volume while 2.0 still runs.
set -e
cd /work/shop
docker compose exec -T web cp /srv/shop/orders.txt /data/orders.txt
sed -i 's/shop:2.0/shop:1.4/' compose.yaml
docker compose down
docker compose up -d
