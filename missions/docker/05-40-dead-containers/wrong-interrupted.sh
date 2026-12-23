#!/usr/bin/env bash
# The report is stopped before it finishes.
docker rm $(docker ps -aq --filter name=report-)
docker run -d --rm --name report-41 report
docker stop report-41
