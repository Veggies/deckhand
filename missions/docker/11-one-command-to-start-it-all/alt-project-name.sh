#!/usr/bin/env bash
# The old containers are only stopped, and Compose gets another project name.
set -e
docker stop web api db
cat > /work/shop/compose.yaml <<'EOF'
services:
  web: {image: shop-web, environment: {API_HOST: backend}, ports: ["80:80"]}
  backend: {image: shop-api, environment: {DB_HOST: database}}
  database: {image: shop-db}
EOF
docker compose -p myshop -f /work/shop/compose.yaml up -d
