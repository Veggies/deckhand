#!/usr/bin/env bash
# It keeps restarting without the setting.
docker rm orders
docker run -d --name orders --restart always orders
