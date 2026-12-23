#!/bin/sh
# Handles one HTTP request.
log() { echo "$(date +%T) $*" >/proc/1/fd/1; }
answer() { printf 'HTTP/1.1 %s\r\nContent-Type: text/plain\r\nConnection: close\r\n\r\n%s\n' "$1" "$2"; }

read -r method path _
while read -r header; do [ "${#header}" -le 1 ] && break; done

if [ "$path" != /products ]; then
  answer '404 Not Found' 'Not found'
  log "$method $path 404"
elif products=$(echo 'SELECT * FROM products' | nc -v -w 3 "$DB_HOST" 5432 2>/tmp/error.$$); then
  answer '200 OK' "$products"
  log "$method $path 200"
else
  answer '503 Service Unavailable' 'The products are not available right now.'
  log "$method $path 503"
  # nc prints nothing when the connection is refused.
  error=$(sed 's/^nc: //' /tmp/error.$$)
  log "ERROR no connection to the database at $DB_HOST:5432: ${error:-Connection refused}"
fi
rm -f /tmp/error.$$
