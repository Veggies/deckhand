#!/usr/bin/env bash
bash /mission/solution.sh
cd /work/market
sed -i 's/LISTEN_ADDRESS: .*/LISTEN_ADDRESS: 127.0.0.1/' compose.yaml
docker compose up -d
