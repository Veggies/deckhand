#!/usr/bin/env bash
docker rm -f guestbook
docker run -d --name guestbook -p 8080:80 -v guestbook-data:/data guestbook:2.0
