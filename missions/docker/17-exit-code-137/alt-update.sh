#!/usr/bin/env bash
# Changes the container that is already there, and also the file for the next night.
docker update --memory 96m --memory-swap 96m sales-report
docker start -a sales-report
sed -i 's/mem_limit: 20m/mem_limit: 96m/' /work/sales/compose.yaml
