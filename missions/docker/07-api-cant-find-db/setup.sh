#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q -t shop-db:1.0 /mission/db >/dev/null
docker build -q -t shop-api:1.0 /mission/api >/dev/null
docker network create shop-net >/dev/null
# The products are only in the container, so a new db container doesn't have them.
docker create --name db --network shop-net shop-db:1.0 >/dev/null
docker cp -q /mission/products.txt db:/data/products.txt
docker start db >/dev/null
mkdir -p /work/shop
install -m 755 /mission/start-api.sh /work/shop/start-api.sh
sh /work/shop/start-api.sh >/dev/null
# The website has already asked for the products.
for _ in $(seq 20); do
  curl -s --noproxy '*' -m 2 http://127.0.0.1:8080/products >/dev/null && break
  sleep .2
done
