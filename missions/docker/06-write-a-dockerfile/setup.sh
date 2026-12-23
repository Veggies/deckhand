#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
mkdir -p /work/menu
cp /mission/files/* /work/menu/
chmod 644 /work/menu/index.html
chmod 755 /work/menu/start.sh
