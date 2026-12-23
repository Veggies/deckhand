#!/usr/bin/env bash
cd /work/prices
sed -i 's/^COPY .*/COPY . \/prices\//' Dockerfile
docker build -q -t prices:1.1 .
docker rm prices
docker run -d --name prices -p 8080:80 -e CURRENCY=USD prices:1.1
