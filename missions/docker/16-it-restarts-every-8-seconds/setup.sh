#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q -t stockroom:3.2 /mission/app >/dev/null
mkdir -p /work/stockroom
cp /mission/compose.yaml /work/stockroom/
cd /work/stockroom
docker compose create >/dev/null 2>&1
docker run --rm -i -v stockroom_stock-data:/data busybox:1.37 sh -c 'cat > /data/stock.csv' < /mission/stock.csv
docker compose start >/dev/null 2>&1
for _ in $(seq 50); do curl -s -o /dev/null -m 1 http://localhost:8080/ && break; sleep .1; done
# The program gets no chance to clean up, the same as in a crash.
docker kill stockroom >/dev/null
docker start stockroom >/dev/null
