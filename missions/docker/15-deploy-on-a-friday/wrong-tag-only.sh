#!/usr/bin/env bash
# Goes back without looking for the new orders.
cd /work/shop && sed -i 's/shop:2.0/shop:1.4/' compose.yaml && docker compose up -d
