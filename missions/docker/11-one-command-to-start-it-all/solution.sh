#!/usr/bin/env bash
set -e
cd /work/shop
docker stop web api db
docker rm web api db
cat > compose.yaml <<'EOF'
services:
  web:
    image: shop-web
    environment:
      API_HOST: api
    ports:
      - "80:80"
  api:
    image: shop-api
    environment:
      DB_HOST: db
  db:
    image: shop-db
EOF
docker compose up -d
