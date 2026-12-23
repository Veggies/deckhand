#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
here=$(cd "$(dirname "$0")" && pwd)
deckhand-reset busybox
for s in app db; do
  docker build -q -t "shop-$s" "$here/app/$s" >/dev/null
  docker image inspect -f '{{.Id}}' "shop-$s" > "/run/deckhand/shop-$s-id"
done
docker builder prune -af >/dev/null
mkdir -p /work/shop
cp "$here/app/compose.yaml" /work/shop/
cd /work/shop
docker compose up -d >/dev/null 2>&1
timeout 5 docker wait shop-app-1 >/dev/null
