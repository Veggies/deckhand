#!/bin/sh
trap 'kill $!; echo "market-web has stopped."; exit 0' TERM INT
echo "market-web 4.0 is starting. The API is $API_URL"
httpd -f -p 80 -h /www &
echo "market-web is ready on port 80."
wait $!
