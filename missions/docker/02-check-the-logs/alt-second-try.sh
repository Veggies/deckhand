#!/usr/bin/env bash
# The first try has no setting, so the name must be freed twice.
docker rm orders
docker run -d --name orders orders
docker rm -f orders
export ORDERS_MODE=live
docker run -d --name orders -e ORDERS_MODE orders
