#!/usr/bin/env bash
# The first new report has no --rm, so it leaves one more container to remove.
docker run report
docker run --rm report
docker rm -f $(docker ps -aq --filter ancestor=report)
