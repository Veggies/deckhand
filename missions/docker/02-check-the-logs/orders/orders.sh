#!/bin/sh
# Takes the orders that customers place on the website.
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }
usage="Use ORDERS_MODE=live for real orders or ORDERS_MODE=test for test orders."

log "INFO  orders 3.2.0 is starting"
case $ORDERS_MODE in
  live | test) ;;
  '') log "ERROR ORDERS_MODE is not set. $usage"; exit 1 ;;
  *) log "ERROR ORDERS_MODE=$ORDERS_MODE is not a valid mode. $usage"; exit 1 ;;
esac

mkdir -p /app/www
echo "{\"service\":\"orders\",\"version\":\"3.2.0\",\"mode\":\"$ORDERS_MODE\"}" > /app/www/index.html
trap 'log "INFO  orders is stopping"; exit 0' INT TERM
httpd -f -p 80 -h /app/www &
log "INFO  taking $ORDERS_MODE orders on port 80"
wait $!
