#!/bin/sh
. /app/http.sh
request
if [ "$path" != /products ]; then
  reply '404 Not Found' text/plain 'not found'
elif [ -z "$DB_HOST" ]; then
  echo "api: GET /products 503, DB_HOST is not set" >&2
  reply '503 Service Unavailable' text/plain 'no database'
elif rows=$(echo 'SELECT name, price FROM products' | nc -w 2 "$DB_HOST" 5432 2>/dev/null) && [ -n "$rows" ]; then
  echo "api: GET /products 200" >&2
  reply '200 OK' text/plain "$rows"
else
  echo "api: GET /products 503, can't connect to $DB_HOST:5432" >&2
  reply '503 Service Unavailable' text/plain 'no database'
fi
