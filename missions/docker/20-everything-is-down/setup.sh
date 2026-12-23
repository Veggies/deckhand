#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
for image in db:8.2 api:4.0 web:4.0; do docker build -q -t "market-$image" "/mission/${image%:*}" >/dev/null & done
docker build -q -t maintenance-page:1.0 /mission/sign >/dev/null
wait
docker run --rm -i -v market-db:/data busybox:1.37 sh -c 'cat > /data/products.csv' < /mission/products.csv
docker run -d --name maintenance-page --restart unless-stopped -p 8080:80 maintenance-page:1.0 >/dev/null
mkdir -p /work/market
cp /mission/compose.yaml /work/market/
cd /work/market
docker compose up -d >/dev/null 2>&1 || true
