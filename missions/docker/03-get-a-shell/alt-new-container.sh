#!/usr/bin/env bash
# The file isn't in the image, so a new container doesn't have it.
docker rm -f status-page
docker run -d --name status-page status-page
