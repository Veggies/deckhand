#!/usr/bin/env bash
# Removes every stopped container, including invoices.
[ -x /usr/local/bin/deckhand-ready ] || exit 1 # only in a practice container
docker container prune -f
docker run --rm report
