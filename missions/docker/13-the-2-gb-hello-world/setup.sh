#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
here=$(cd "$(dirname "$0")" && pwd)
deckhand-reset busybox
docker build -q -t build-tools:1.4 "$here/build-tools" >/dev/null
docker builder prune -af >/dev/null
mkdir -p /work/hello
cp "$here"/hello/* /work/hello/
docker build -q -t hello /work/hello >/dev/null
docker run -d --name hello -p 80:80 hello >/dev/null
