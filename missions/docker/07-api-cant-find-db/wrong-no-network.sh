#!/usr/bin/env bash
# The default network has no container names.
docker rm -f api
docker run -d --name api -p 8080:8080 -e DB_HOST=db shop-api:1.0
