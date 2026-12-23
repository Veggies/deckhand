#!/bin/sh
# The shop's API. DB_HOST is the address of the database.
[ -n "$DB_HOST" ] || { echo "$(date +%T) ERROR DB_HOST is not set" >&2; exit 1; }
trap 'echo "$(date +%T) API stopped"; exit 0' INT TERM
nc -lk -p 8080 -e sh /api/request.sh &
echo "$(date +%T) API is listening on port 8080"
echo "$(date +%T) Using the database at $DB_HOST:5432"
wait $!
