#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
here=$(cd "$(dirname "$0")" && pwd)
deckhand-reset busybox
cp -r "$here/feedback" /work/
cd /work/feedback
docker build -q -t feedback . >/dev/null
docker compose up -d >/dev/null 2>&1
for _ in $(seq 40); do curl -sf --noproxy '*' -m 1 http://127.0.0.1/ >/dev/null && break; sleep .1; done
for text in 'The new menu is great' 'Please add a table by the window' 'The soup was cold'; do
  curl -sf --noproxy '*' -m 5 --data-urlencode "message=$text" http://127.0.0.1/ >/dev/null
done
docker compose stop >/dev/null 2>&1
