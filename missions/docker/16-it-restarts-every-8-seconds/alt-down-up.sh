#!/usr/bin/env bash
# Stops everything first, deletes the file on the server's disk, then starts again with another policy.
cd /work/stockroom && docker compose down
rm "$(docker volume inspect -f '{{.Mountpoint}}' stockroom_stock-data)/stockroom.lock"
sed -i 's/restart: always/restart: unless-stopped/' compose.yaml
docker compose up -d
