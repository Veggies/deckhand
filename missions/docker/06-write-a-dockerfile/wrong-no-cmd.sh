#!/usr/bin/env bash
# The image has the files, but only the command after the image name starts the page.
cd /work/menu
printf 'FROM busybox:1.37\nCOPY . /menu/\n' > Dockerfile
docker build -q -t menu .
docker run -d -p 8080:80 menu sh /menu/start.sh
