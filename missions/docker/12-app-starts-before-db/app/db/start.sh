#!/bin/sh
trap 'echo "db: stopped"; exit 0' INT TERM
echo "db: starting"
echo "db: reading the data files"
sleep 10 &
wait $!
tcpsvd 0.0.0.0 5432 /app/answer.sh &
echo "db: ready to accept connections on port 5432"
wait $!
