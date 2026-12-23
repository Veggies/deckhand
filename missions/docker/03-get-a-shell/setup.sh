#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q -t status-page /mission/status-page >/dev/null
docker rmi busybox:1.37 >/dev/null
docker run -d --name status-page status-page >/dev/null
docker exec status-page sh -c 'echo "Database upgrade on Sunday, December 20" > /app/maintenance.on'
# A few visitors, so that the log shows what they got.
ip=$(docker container inspect -f '{{.NetworkSettings.Networks.bridge.IPAddress}}' status-page)
until curl -s -A uptime-probe --noproxy '*' -m 3 "http://$ip/" >/dev/null; do sleep .1; done
for _ in 1 2 3; do curl -s --noproxy '*' -m 3 "http://$ip/" >/dev/null; done
