#!/usr/bin/env bash
# The disk has room now, but the log has no limit.
truncate -s 0 "$(docker inspect -f '{{.LogPath}}' scanner)"
docker volume rm import-test
