#!/bin/sh
# Checks the tickets at the door. It loads every ticket of the season first.
trap 'echo "Scanner has stopped."; exit 0' TERM INT
echo "Scanner 1.9 is starting."
awk 'BEGIN {
  for (i = 1; i <= 300000; i++)
    printf "DEBUG ticket %d loaded, screen %d, row %d, seat %d, status valid\n", 5000000 + i, i % 6 + 1, i % 18 + 1, i % 24 + 1
}'
echo "Loaded 300000 tickets."
n=0
while :; do
  n=$((n + 1))
  echo "DEBUG door $((n % 3 + 1)) is waiting for a ticket"
  sleep 1
done
