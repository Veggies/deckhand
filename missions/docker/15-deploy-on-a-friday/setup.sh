#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
here=$(cd "$(dirname "$0")" && pwd)
deckhand-reset busybox
for v in 1.4 1.5 2.0; do
  docker build -q --build-arg VERSION=$v -t shop:$v "$here/app" >/dev/null
done
docker builder prune -af >/dev/null
cp -r "$here/shop" /work/
cd /work/shop

# The orders from before the deploy are in the volume when version 2.0 starts.
docker compose create >/dev/null 2>&1
docker cp -q "$here/orders.txt" shop-web-1:/data/orders.txt
docker compose up -d >/dev/null 2>&1
for _ in $(seq 40); do curl -sf --noproxy '*' -m 1 http://127.0.0.1/ >/dev/null && break; sleep .1; done
order() { curl -s --noproxy '*' -m 5 -d "item=$1&quantity=$2&pay=$3" http://127.0.0.1/orders >/dev/null; }
order shirt 2 invoice
order mug 1 card
order poster 3 invoice
order mug 2 card
order mug 2 invoice
[ "$(curl -s --noproxy '*' -m 5 http://127.0.0.1/orders | wc -l)" = 8 ]
