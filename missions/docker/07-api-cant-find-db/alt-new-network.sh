#!/usr/bin/env bash
# Another network, with another name for db on it.
docker network create backend
docker network connect --alias database backend db
docker rm -f api
docker run -d --name api --network backend -p 8080:8080 -e DB_HOST=database shop-api:1.0
