#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q --build-arg VERSION=1.0 -t shop:1.0 /mission/shop >/dev/null
docker build -q --build-arg VERSION=2.0 -t shop:2.0 /mission/shop >/dev/null
docker rmi busybox:1.37 >/dev/null
docker image inspect -f '{{.Id}}' shop:2.0 > /run/deckhand/shop-id
docker run -d --name shop-old -p 80:8080 shop:1.0 >/dev/null
# The teammate's attempt. It fails, and leaves a container that never started.
docker run -d --name shop -p 80:8080 shop:2.0 >/dev/null 2>&1 || true
[ "$(docker container inspect -f '{{.State.Status}}' shop)" = created ]
