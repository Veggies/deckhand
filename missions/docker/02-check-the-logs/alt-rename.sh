#!/usr/bin/env bash
# The old container is renamed instead of removed, and the new one gets its name later.
docker rename orders orders-old
docker rename "$(docker run -d --env ORDERS_MODE=live orders)" orders
