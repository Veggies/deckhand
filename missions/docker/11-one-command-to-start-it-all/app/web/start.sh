#!/bin/sh
trap 'echo "web: stopped"; exit 0' INT TERM
tcpsvd 0.0.0.0 80 /app/answer.sh &
echo "web: listening on port 80"
wait $!
