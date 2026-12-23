#!/usr/bin/env bash
# Copies only the stock list to a new volume.
cd /work/stockroom && docker compose down
docker run --rm -v stockroom_stock-data:/from -v stockroom_stock-new:/to busybox:1.37 cp /from/stock.csv /to/
sed -i 's/stock-data/stock-new/' compose.yaml
docker compose up -d
