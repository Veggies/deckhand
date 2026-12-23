#!/usr/bin/env bash
# Fills the volume with another container, and uses --mount and another name.
set -e
cd /work
docker cp guestbook-old:/data ./backup
docker volume create entries
docker run --rm -v entries:/to -v /work/backup:/from busybox:1.37 cp /from/entries.txt /to/
docker stop guestbook
docker run -d --name guestbook-new -p 8080:80 --mount type=volume,source=entries,target=/data guestbook:2.0
