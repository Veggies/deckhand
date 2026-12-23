#!/usr/bin/env bash
# The new container uses the developer's folder too.
cd /work/prices
docker tag prices:1.0 prices:1.1
docker rm prices
docker run -d --name prices -p 8080:80 -v /work/prices:/prices -e CURRENCY=CAD prices:1.1
