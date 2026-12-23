#!/bin/sh
trap 'kill $!; echo "helpdesk-api has stopped."; exit 0' TERM INT
echo "helpdesk-api 2.0 is starting."
echo "Loaded $(grep -c '"id"' /srv/tickets.json) open tickets."
httpd -f -p "$HOST:$PORT" -h /srv &
echo "Listening on http://$HOST:$PORT"
wait $!
