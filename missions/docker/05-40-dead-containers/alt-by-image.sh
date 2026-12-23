#!/usr/bin/env bash
# Finds the containers by their image, and runs the report in the background.
docker ps -a --filter ancestor=report --format '{{.Names}}' | xargs docker rm
docker run -d --rm report
sleep 4
