#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q --build-arg VERSION=1.0 -t guestbook:1.0 /mission/app >/dev/null
docker build -q --build-arg VERSION=2.0 -t guestbook:2.0 /mission/app >/dev/null
# The old container has the entries. It was stopped and renamed for the new version.
mkdir -p /tmp/data && cp /mission/entries.txt /tmp/data/
docker create --name guestbook-old -p 8080:80 guestbook:1.0 >/dev/null
docker cp -q /tmp/data guestbook-old:/
rm -r /tmp/data
docker start guestbook-old >/dev/null
for _ in $(seq 25); do docker logs guestbook-old 2>&1 | grep -q started && break; sleep .2; done
docker stop guestbook-old >/dev/null
docker run -d --name guestbook -p 8080:80 guestbook:2.0 >/dev/null
