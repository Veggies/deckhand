#!/bin/sh
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }
mkdir -p /app/www
echo "<h1>Welcome to the shop</h1><p>Shop version $SHOP_VERSION</p>" > /app/www/index.html
trap 'log "shop $SHOP_VERSION is stopping"; exit 0' INT TERM
httpd -f -p 8080 -h /app/www &
log "shop $SHOP_VERSION is listening on port 8080"
wait $!
