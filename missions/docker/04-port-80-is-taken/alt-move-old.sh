#!/usr/bin/env bash
# The old version stays available on another port.
docker rm -f shop-old shop
docker run -d --name shop-old -p 8080:8080 shop:1.0
docker run -d --name shop -p 80:8080 shop:2.0
