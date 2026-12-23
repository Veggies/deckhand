#!/usr/bin/env bash
set -e
. /mission/lib.sh
mkdir -p /work
grep -q '"id": "docker-07"' /mission/mission.json
test -r /opt/deckhand/start.sh
broken >/work/state
