#!/usr/bin/env bash
bash /mission/solution.sh
cd /work/market
sed -i '/mem_limit/d' compose.yaml
docker compose up -d
