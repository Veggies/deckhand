#!/usr/bin/env bash
sed -i 's/mem_limit: 20m/mem_limit: 1g/' /work/sales/compose.yaml
cd /work/sales && docker compose up -d && docker wait sales-report
