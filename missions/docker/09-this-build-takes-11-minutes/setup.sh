#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
rm -f /run/deckhand/install-step
cp -r /mission/files /work/handbook
find /work/handbook -type f -exec chmod 644 {} +
