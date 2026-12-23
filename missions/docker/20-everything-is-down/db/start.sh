#!/bin/sh
# market-db keeps the products in /data/products.csv and serves them on port 5432.
log() { echo "$(date '+%H:%M:%S') $*"; }
trap 'kill $cache $server 2>/dev/null; log "market-db has stopped."; exit 0' TERM INT
log "market-db 8.2 is starting."
if [ ! -e /data/products.csv ]; then
  log "/data is empty, so a new database is created."
  echo "product,price" > /data/products.csv
fi
log "Reserving 40 MB of memory for the cache."
awk 'BEGIN {
  block = "0123456789abcdef"
  while (length(block) < 65536) block = block block
  for (i = 0; i < 640; i++) cache[i] = block i
  print "ready" > "/tmp/cache"; close("/tmp/cache")
  while (1) system("sleep 5")
}' &
cache=$!
while [ ! -e /tmp/cache ]; do
  kill -0 $cache 2>/dev/null || { wait $cache; exit $?; }
  sleep .2
done
httpd -f -p 5432 -h /data &
server=$!
log "Opened the database with $(($(wc -l < /data/products.csv) - 1)) products."
log "market-db is ready on port 5432."
wait $server
