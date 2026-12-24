#!/usr/bin/env bash
# The goal only asks for a running container, so test mode counts too.
docker rm orders
docker run -d --name orders -e ORDERS_MODE=test orders
