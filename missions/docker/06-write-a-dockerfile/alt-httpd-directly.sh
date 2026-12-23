#!/usr/bin/env bash
# Starts the web server without start.sh, from another folder, with a tag and a name.
set -e
cd /work/menu
cat > Dockerfile <<'D'
FROM busybox:1.37
COPY index.html /www/index.html
CMD httpd -f -p 80 -h /www
D
docker build -q -t menu:latest .
docker run -d --name menu-page --restart always -p 8080:80 menu:latest
