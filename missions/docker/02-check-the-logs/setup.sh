#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q -t orders /mission/orders >/dev/null
docker rmi busybox:1.37 >/dev/null
docker image inspect -f '{{.Id}}' orders > /run/deckhand/orders-id
# The teammate's attempt. The program exits with an error.
docker run -d --name brave_turing orders >/dev/null
docker wait brave_turing >/dev/null
