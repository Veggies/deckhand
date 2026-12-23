#!/usr/bin/env bash
# The new db container has no products.
docker rm -f api db
docker run -d --name db --network shop-net shop-db:1.0
docker run -d --name api --network shop-net -p 8080:8080 -e DB_HOST=db shop-api:1.0
