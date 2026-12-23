#!/usr/bin/env bash
# Without Compose, with a new volume that gets a copy of the messages, and with user and group IDs.
set -e
cd /work/feedback
sed -i 's|^COPY app /app|COPY --chown=1000:1000 app /app\nUSER 1000:1000|' Dockerfile
docker build -t feedback:2 .
docker cp feedback-web-1:/data/messages.txt /tmp/messages.txt
docker run --rm -v new:/data -v /tmp:/from busybox:1.37 sh -c 'cp /from/messages.txt /data/ && chown -R 1000:1000 /data'
docker compose down
docker run -d --name feedback -p 80:8080 -v new:/data feedback:2
