#!/usr/bin/env bash
docker rm orders
docker run -d --name orders orders -e ORDERS_MODE=live
