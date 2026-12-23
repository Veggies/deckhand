#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
# Stop the watcher of an earlier run. It has its own process group.
if [ -s /run/deckhand/watch-pid ]; then kill -- "-$(cat /run/deckhand/watch-pid)" 2>/dev/null || true; fi
rm -f /run/deckhand/watch-pid /run/deckhand/report-done
deckhand-reset busybox
docker build -q --build-arg VERSION=2.0 -t shop:2.0 /mission/shop >/dev/null
docker build -q -t invoices /mission/invoices >/dev/null
docker build -q -t report /mission/report >/dev/null
docker rmi busybox:1.37 >/dev/null
docker image inspect -f '{{.Id}}' report > /run/deckhand/report-id

# Without a network the containers start twice as fast.
seq -w 1 20 | xargs -P 20 -I{} docker run -d --network none --name report-{} report >/dev/null
docker run -d --name invoices invoices > /run/deckhand/invoices-id
docker run -d --name shop -p 80:8080 shop:2.0 >/dev/null
seq -w 21 40 | xargs -P 20 -I{} docker run -d --network none --name report-{} report >/dev/null
docker ps -aq --filter name=report- --filter name=invoices | xargs docker wait >/dev/null

# From here on, watch.sh records the reports that the player runs.
setsid bash /mission/watch.sh "$(date +%s)" </dev/null >/dev/null 2>&1 &
echo $! > /run/deckhand/watch-pid
