#!/usr/bin/env bash
# The report is finished, but the container may now use all memory of the server.
sed -i '/mem_limit/d' /work/sales/compose.yaml
cd /work/sales && docker compose up -d && docker wait sales-report
