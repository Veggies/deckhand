#!/usr/bin/env bash
docker rm shop
docker run -d --name shop -p 8080:8080 shop:2.0
