#!/usr/bin/env bash
docker rm -f api
docker run -d --name api --network shop-net -p 8080:8080 -e DB_HOST=db shop-api:1.0
