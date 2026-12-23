#!/usr/bin/env bash
[ -x /usr/local/bin/deckhand-ready ] || exit 1 # only in a practice container
docker rm $(docker ps -aq --filter status=exited)
docker run --rm report
