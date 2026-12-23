#!/usr/bin/env bash
cd /work/menu
printf 'FROM busybox:1.37\nCOPY . /menu/\nCMD ["sh", "/menu/start.sh"]\n' > Dockerfile
docker build -q -t menu .
docker run -d menu
