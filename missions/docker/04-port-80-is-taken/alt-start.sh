#!/usr/bin/env bash
# Starts the container that the failed attempt left behind.
docker stop shop-old
docker start shop
