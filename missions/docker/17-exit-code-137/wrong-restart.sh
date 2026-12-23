#!/usr/bin/env bash
sed -i 's/mem_limit: 20m/mem_limit: 20m\n    restart: on-failure:3/' /work/sales/compose.yaml
cd /work/sales && docker compose up -d; sleep 15
