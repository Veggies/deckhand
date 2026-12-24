#!/usr/bin/env bash
# The old container still has the name, so Docker refuses the new one.
docker run -d --name orders -e ORDERS_MODE=live orders
