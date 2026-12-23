#!/usr/bin/env bash
docker rm $(docker ps -aq --filter name=report-)
docker run --rm report
