#!/bin/sh
trap 'echo "shop: stopped"; exit 0' INT TERM
. /app/checkout.sh
echo "shop: version $(cat /app/VERSION)"
mkdir -p "$(dirname "$orders")"
if [ "$orders" != /data/orders.txt ] && [ ! -f "$orders" ] && [ -f /data/orders.txt ]; then
  cp /data/orders.txt "$orders"
  echo "shop: copied $(wc -l < "$orders") orders from /data/orders.txt"
fi
touch "$orders"
echo "shop: saving orders in $orders"
tcpsvd 0.0.0.0 80 sh /app/answer.sh &
echo "shop: listening on port 80"
wait $!
