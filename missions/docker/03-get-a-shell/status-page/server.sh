#!/bin/sh
trap 'echo "$(date "+%Y-%m-%d %H:%M:%S") status-page is stopping"; exit 0' INT TERM
httpd -f -p 80 -h /app/www &
echo "$(date '+%Y-%m-%d %H:%M:%S') status-page 1.4.0 is listening on port 80"
wait $!
