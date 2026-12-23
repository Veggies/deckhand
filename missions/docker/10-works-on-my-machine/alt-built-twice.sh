#!/usr/bin/env bash
# The image was built again after the container was started.
set -e
cd /work/prices
sed -i 's/^COPY .*/COPY start.sh header.html prices.csv \/prices\//' Dockerfile
docker build -q -t prices:1.1 .
docker rename prices prices-old
docker run -d --name prices --restart always -p 8080:80 -e CURRENCY=CAD prices:1.1
docker build -q -t prices:1.1 .
