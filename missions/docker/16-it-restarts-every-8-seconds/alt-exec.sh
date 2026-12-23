#!/usr/bin/env bash
# Deletes the file from inside the container, in the seconds in which it is up.
for _ in $(seq 100); do docker exec stockroom rm /data/stockroom.lock 2>/dev/null && break; sleep .5; done
sleep 2
