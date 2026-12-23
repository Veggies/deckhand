#!/usr/bin/env bash
docker run -d --name orders orders -e ORDERS_MODE=live
