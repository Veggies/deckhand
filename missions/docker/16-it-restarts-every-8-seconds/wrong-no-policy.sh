#!/usr/bin/env bash
# The container works, but Docker won't start it again after a crash.
docker update --restart no stockroom
docker run --rm -v stockroom_stock-data:/data busybox:1.37 rm /data/stockroom.lock
docker restart stockroom
