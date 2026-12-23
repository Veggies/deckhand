#!/usr/bin/env bash
# Deletes the tools in a later layer, which doesn't make the image smaller.
set -e
cd /work/hello
echo 'RUN rm -rf /opt/build-tools' >> Dockerfile
docker build -t hello .
docker rm -f hello
docker run -d --name hello -p 80:80 hello
