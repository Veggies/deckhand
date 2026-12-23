#!/usr/bin/env bash
cd /work/sales
sed -i 's/mem_limit: 20m/mem_limit: 128m/' compose.yaml
docker compose up -d
docker wait sales-report
