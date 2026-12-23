#!/usr/bin/env bash
# Adds only the new orders to the ones in the volume, and gives the good version another tag.
set -e
cd /work/shop
docker compose exec -T web sh -c 'tail -n 3 /srv/shop/orders.txt >> /data/orders.txt'
docker tag shop:1.4 shop:stable
sed -i 's/shop:2.0/shop:stable/' compose.yaml
docker compose up -d
