#!/bin/sh
trap 'echo "app: stopped"; exit 0' INT TERM
db=${DB_HOST:-localhost}
echo "app: connecting to the database at $db:5432"
if ! error=$(echo 'SELECT 1' | nc -w 2 "$db" 5432 2>&1) || [ "$error" != 1 ]; then
  error=${error#nc: }
  echo "app: error: can't connect to $db:5432: ${error:-Connection refused}"
  echo "app: no database, stopping"
  exit 1
fi
echo "app: connected to the database"
tcpsvd 0.0.0.0 80 /app/answer.sh &
echo "app: listening on port 80"
wait $!
