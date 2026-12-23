#!/usr/bin/env bash
# Repairs the page with docker run, without Compose.
docker rm -f api
docker run -d --name api --network shop-net -e DB_HOST=db shop-api
