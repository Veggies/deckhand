#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q -t orders /mission/orders >/dev/null
docker rmi busybox:1.37 >/dev/null
docker image inspect -f '{{.Id}}' orders > /run/deckhand/orders-id
# Started without ORDERS_MODE, so the program exits with an error.
docker run -d --name orders orders >/dev/null
docker wait orders >/dev/null
