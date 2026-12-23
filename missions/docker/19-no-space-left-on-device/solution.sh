#!/usr/bin/env bash
docker volume rm import-test
cd /work/cinema
sed -i 's|^    container_name: scanner|&\n    logging:\n      driver: json-file\n      options:\n        max-size: 5m\n        max-file: "2"|' compose.yaml
docker compose up -d
sleep 3
