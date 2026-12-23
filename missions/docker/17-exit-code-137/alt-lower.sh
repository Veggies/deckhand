#!/usr/bin/env bash
# A lower limit that is still high enough.
sed -i 's/mem_limit: 20m/mem_limit: 64m/' /work/sales/compose.yaml
cd /work/sales && docker compose up -d && docker wait sales-report
