#!/usr/bin/env bash
set -e
cd /work
docker cp guestbook-old:/data/entries.txt .
docker rm -f guestbook
docker run -d --name guestbook -p 8080:80 -v guestbook-data:/data guestbook:2.0
docker cp entries.txt guestbook:/data/
