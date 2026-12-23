#!/bin/sh
trap 'kill $!; echo "helpdesk-web has stopped."; exit 0' TERM INT
echo "helpdesk-web 1.7 is starting. The API is $API_URL"
httpd -f -p 80 -h /www &
echo "Listening on http://0.0.0.0:80"
wait $!
