#!/bin/sh
# The shop's database. It answers queries on port 5432.
trap 'echo "$(date +%T) Database stopped"; exit 0' INT TERM
echo "$(date +%T) Data file /data/products.txt has $(wc -l < /data/products.txt) products"
nc -lk -p 5432 -e sh /db/query.sh &
echo "$(date +%T) Ready for connections on port 5432"
wait $!
