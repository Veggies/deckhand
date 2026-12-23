#!/usr/bin/env bash
cd /work/helpdesk
sed -i 's/HOST=127.0.0.1/HOST=0.0.0.0/' api/Dockerfile
docker compose up -d --build
