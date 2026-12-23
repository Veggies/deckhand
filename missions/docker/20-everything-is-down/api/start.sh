#!/bin/sh
log() { echo "$(date '+%H:%M:%S') $*"; }
trap 'kill $server 2>/dev/null; log "market-api has stopped."; exit 0' TERM INT
log "market-api 4.0 is starting."
try=1
until error=$(wget -q -T 2 -O /dev/null "http://$DB_HOST:5432/products.csv" 2>&1); do
  log "Could not connect to the database at $DB_HOST:5432, attempt $try of 3: ${error#wget: }"
  [ $try = 3 ] && { log "ERROR: No database, so market-api stops."; exit 1; }
  try=$((try + 1))
  sleep 1
done
log "Connected to the database at $DB_HOST:5432."
httpd -f -p "$LISTEN_ADDRESS:3000" -h /srv &
server=$!
log "Listening on $LISTEN_ADDRESS:3000."
wait $server
