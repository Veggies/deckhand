#!/bin/sh
# Stockroom shows what is in the warehouse. The stock list is /data/stock.csv.
lock=/data/stockroom.lock
log() { echo "$(date '+%H:%M:%S') $*"; }

trap 'log "Stockroom has stopped."; exit 143' TERM INT
log "Stockroom 3.2 is starting."

# Only one copy may use the stock list at a time.
tries=0
while [ -e "$lock" ]; do
  if [ $tries = 8 ]; then
    log "ERROR: Could not open the stock list, because $lock already exists. Is another copy of Stockroom using /data?"
    exit 1
  fi
  tries=$((tries + 1))
  sleep 1
done
echo "container $(hostname), started $(date '+%Y-%m-%d %H:%M:%S')" > "$lock"
trap 'rm -f "$lock"; log "Stockroom has stopped."; exit 0' TERM INT

[ -e /data/stock.csv ] || echo "item,count" > /data/stock.csv
log "Opened the stock list with $(($(wc -l < /data/stock.csv) - 1)) items."
httpd -f -p 80 -h /www &
log "Stockroom is ready on port 80."
wait $!
