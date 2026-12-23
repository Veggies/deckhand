#!/usr/bin/env bash
# The report runs, but its container is removed by hand.
docker run --name report-41 report
docker rm $(docker ps -aq --filter name=report-)
