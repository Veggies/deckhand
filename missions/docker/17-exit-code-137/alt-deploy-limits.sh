#!/usr/bin/env bash
# The other way to write the limit in a Compose file, and a one-time container.
sed -i 's/    mem_limit: 20m/    deploy: {resources: {limits: {memory: 100M}}}/' /work/sales/compose.yaml
cd /work/sales && docker compose run --rm sales-report
