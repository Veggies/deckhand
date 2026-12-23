#!/usr/bin/env bash
# Frees the disk, but the new container's log fills it again.
docker volume rm import-test
cd /work/cinema && docker compose up -d --force-recreate scanner
sleep 6
