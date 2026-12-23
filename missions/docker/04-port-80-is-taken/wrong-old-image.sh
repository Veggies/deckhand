#!/usr/bin/env bash
docker rm -f shop-old shop
docker run -d --name shop -p 80:8080 shop:1.0
