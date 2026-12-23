#!/usr/bin/env bash
# Another file name, environment as a list, its own network, and container names from the README.
set -e
cd /work/shop
docker rm -f web api db
cat > docker-compose.yml <<'EOF'
version: "3.8"
services:
  db:
    image: shop-db:latest
    container_name: db
    networks: [shop-net]
  api:
    image: shop-api:latest
    container_name: api
    depends_on: [db]
    environment:
      - DB_HOST=db
    networks: [shop-net]
  web:
    image: shop-web:latest
    container_name: web
    depends_on: [api]
    restart: unless-stopped
    environment:
      - API_HOST=api
    ports: ["80:80"]
    networks: [shop-net]
networks:
  shop-net:
    external: true
EOF
docker compose up -d
