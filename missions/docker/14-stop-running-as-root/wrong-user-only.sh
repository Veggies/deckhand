#!/usr/bin/env bash
# Adds USER, but the files still belong to root.
cd /work/feedback && sed -i 's/^CMD/USER app\nCMD/' Dockerfile && docker build -t feedback . && docker compose up -d
