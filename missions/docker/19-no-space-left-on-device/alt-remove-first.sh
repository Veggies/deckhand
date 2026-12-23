#!/usr/bin/env bash
# Removes the container before anything else, then uses one log file of 10 MB.
cd /work/cinema
docker rm -f scanner
sed -i 's|^    container_name: scanner|&\n    logging: {options: {max-size: "10m"}}|' compose.yaml
docker compose up -d
docker volume rm import-test
sleep 3
