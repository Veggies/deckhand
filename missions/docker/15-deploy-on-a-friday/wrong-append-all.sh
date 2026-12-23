#!/usr/bin/env bash
# The old orders are in the list twice.
cd /work/shop
docker compose exec -T web sh -c 'cat /srv/shop/orders.txt >> /data/orders.txt'
sed -i 's/shop:2.0/shop:1.4/' compose.yaml && docker compose up -d
