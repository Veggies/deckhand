#!/usr/bin/env bash
# Named after it was started, and the old container is removed.
docker rm brave_turing
docker rename "$(docker run -d --env ORDERS_MODE=live orders)" orders
