#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
here=$(cd "$(dirname "$0")" && pwd)
deckhand-reset busybox
for s in web api db; do
  docker build -q -t "shop-$s" "$here/app/$s" >/dev/null
  docker image inspect -f '{{.Id}}' "shop-$s" > "/run/deckhand/shop-$s-id"
done
docker builder prune -af >/dev/null
mkdir -p /work/shop
cp "$here/app/README.md" /work/shop/
docker network create shop-net >/dev/null
docker run -d --name db --network shop-net shop-db >/dev/null
docker run -d --name api --network shop-net shop-api >/dev/null
docker run -d --name web --network shop-net -e API_HOST=api -p 80:80 shop-web >/dev/null
