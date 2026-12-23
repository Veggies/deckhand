#!/usr/bin/env bash
# Works until db gets another address.
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db)
docker rm -f api
docker run -d --name api --network shop-net -p 8080:8080 -e DB_HOST="$ip" shop-api:1.0
