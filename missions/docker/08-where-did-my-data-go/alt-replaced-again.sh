#!/usr/bin/env bash
# Replaces the container a second time and removes everything that is old.
set -e
cd /work
docker cp guestbook-old:/data/entries.txt .
docker rm -f guestbook guestbook-old
docker run -d --name guestbook -p 8080:80 -v book:/data guestbook:2.0
docker cp entries.txt guestbook:/data/entries.txt
curl -s --data 'Ana: New entry' http://localhost:8080/ >/dev/null
docker rm -f guestbook
docker run -d --name guestbook -p 8080:80 -v book:/data guestbook:2.0
