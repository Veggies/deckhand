#!/usr/bin/env bash
set -e
cd /work/shop
cat > compose.yaml <<'EOF'
services:
  app:
    image: shop-app
    environment:
      DB_HOST: db
    ports:
      - "80:80"
    depends_on:
      db:
        condition: service_healthy

  db:
    image: shop-db
    healthcheck:
      test: ["CMD", "db-ready"]
      interval: 2s
      retries: 15
EOF
docker compose up -d
