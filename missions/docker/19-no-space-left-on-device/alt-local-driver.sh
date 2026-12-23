#!/usr/bin/env bash
# Empties the log file first, and uses another log driver without Compose.
truncate -s 0 "$(docker inspect -f '{{.LogPath}}' scanner)"
docker rm -f scanner
docker run -d --name scanner --log-driver local --log-opt max-size=2m --log-opt max-file=3 scanner:1.9
docker volume rm import-test
sleep 3
