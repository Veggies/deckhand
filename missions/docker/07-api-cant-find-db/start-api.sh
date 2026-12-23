#!/bin/sh
# Starts the shop's API.
docker run -d --name api --network shop-net -p 8080:8080 -e DB_HOST=localhost shop-api:1.0
