#!/usr/bin/env bash
docker rm -f shop-old shop
docker run -d --name shop -p 0.0.0.0:80:8080 --restart unless-stopped shop:2.0
