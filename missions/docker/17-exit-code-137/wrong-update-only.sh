#!/usr/bin/env bash
# Works once. The next run from compose.yaml gets the old limit again.
docker update --memory 96m --memory-swap 96m sales-report
docker start -a sales-report
