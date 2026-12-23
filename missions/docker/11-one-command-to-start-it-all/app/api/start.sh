#!/bin/sh
trap 'echo "api: stopped"; exit 0' INT TERM
[ -n "$DB_HOST" ] || echo "api: DB_HOST is not set"
tcpsvd 0.0.0.0 8080 /app/answer.sh &
echo "api: listening on port 8080"
wait $!
