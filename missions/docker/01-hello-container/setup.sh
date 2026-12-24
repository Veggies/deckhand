#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
mkdir -p /work /run/deckhand
docker ps -aq | xargs -r docker rm -f -v >/dev/null
docker network ls -q --filter type=custom | xargs -r docker network rm >/dev/null
docker images -q | sort -u | xargs -r docker rmi -f >/dev/null
docker load -q -i /opt/images/hello-container.tar >/dev/null
docker image inspect -f '{{.Id}}' hello-container > /run/deckhand/hello-container-id
