#!/usr/bin/env bash
docker stop shop-old
docker rm shop
docker run -d --name shop -p 80:8080 shop:2.0
