#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
cp -r /mission/files /work/prices
find /work/prices -type f -exec chmod 644 {} +
docker build -q -t prices:1.0 /work/prices >/dev/null
docker run -d --name prices-dev -p 8081:80 -v /work/prices:/prices -e CURRENCY=CAD prices:1.0 >/dev/null
docker run -d --name prices -p 8080:80 prices:1.0 >/dev/null
