#!/usr/bin/env bash
docker cp guestbook-old:/data/entries.txt /work/
docker rm -f guestbook
docker run -d --name guestbook -p 8080:80 -v /data guestbook:2.0
docker cp /work/entries.txt guestbook:/data/
