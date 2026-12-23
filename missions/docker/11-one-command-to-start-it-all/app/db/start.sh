#!/bin/sh
trap 'echo "db: stopped"; exit 0' INT TERM
tcpsvd 0.0.0.0 5432 /app/answer.sh &
echo "db: ready to accept connections on port 5432"
wait $!
