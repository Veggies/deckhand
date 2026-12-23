#!/usr/bin/env bash
cd /work/menu
printf 'FROM busybox:1.37\nCMD ["sh", "/work/menu/start.sh"]\n' > Dockerfile
docker build -q -t menu .
docker run -d -p 8080:80 menu
