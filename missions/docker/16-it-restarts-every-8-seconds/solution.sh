#!/usr/bin/env bash
docker run --rm -v stockroom_stock-data:/data busybox:1.37 rm /data/stockroom.lock
docker restart stockroom
