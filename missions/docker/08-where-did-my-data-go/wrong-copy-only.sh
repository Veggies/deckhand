#!/usr/bin/env bash
# The entries are back, but the next replacement loses them again.
docker cp guestbook-old:/data/entries.txt /work/
docker cp /work/entries.txt guestbook:/data/
