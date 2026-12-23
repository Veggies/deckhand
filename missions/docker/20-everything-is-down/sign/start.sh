#!/bin/sh
trap 'kill $!; exit 0' TERM INT
mkdir -p /www
echo "<h1>The market is moving to a new server. We are back at 08:00.</h1>" > /www/index.html
httpd -f -p 80 -h /www &
echo "The maintenance page is ready on port 80."
wait $!
