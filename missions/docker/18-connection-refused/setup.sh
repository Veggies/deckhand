#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
cp -r /mission/helpdesk /work/helpdesk
cd /work/helpdesk
docker compose build -q >/dev/null 2>&1
docker compose up -d >/dev/null 2>&1
for _ in $(seq 50); do curl -s -o /dev/null -m 1 http://localhost:8080/ && break; sleep .1; done
