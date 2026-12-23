#!/usr/bin/env bash
# The right version runs, but compose.yaml still says 2.0.
cd /work/shop
docker cp shop-web-1:/srv/shop/orders.txt orders.txt
docker compose down
docker run -d --name web -p 80:80 -v shop_orders:/data shop:1.4
docker cp orders.txt web:/data/orders.txt
