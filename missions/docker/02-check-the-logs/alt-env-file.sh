#!/usr/bin/env bash
# The setting comes from a file, with a port and a restart policy.
echo ORDERS_MODE=live > /work/orders.env
docker rm orders
docker run -d --name orders --env-file /work/orders.env -p 8080:80 --restart unless-stopped orders:latest
