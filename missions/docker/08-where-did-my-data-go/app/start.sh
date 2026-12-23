#!/bin/sh
# The guestbook. It keeps its entries in /data/entries.txt.
trap 'echo "$(date +%T) Guestbook stopped"; exit 0' INT TERM
mkdir -p /data
[ -f /data/entries.txt ] || { : > /data/entries.txt; echo "$(date +%T) Created /data/entries.txt"; }
echo "$(date +%T) Guestbook $VERSION started with $(wc -l < /data/entries.txt) entries in /data/entries.txt"
httpd -f -p 80 -h /guestbook/www &
wait $!
