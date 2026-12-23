#!/usr/bin/env bash
docker stop shop-old
docker rm shop
docker run -d --name shop -p 8080:80 shop:2.0
