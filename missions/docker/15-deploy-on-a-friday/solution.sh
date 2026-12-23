#!/usr/bin/env bash
set -e
cd /work/shop
docker cp shop-web-1:/srv/shop/orders.txt orders.txt
sed -i 's/shop:2.0/shop:1.4/' compose.yaml
docker compose up -d
docker cp orders.txt shop-web-1:/data/orders.txt
