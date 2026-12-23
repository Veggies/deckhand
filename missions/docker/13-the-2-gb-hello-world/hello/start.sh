#!/bin/sh
trap 'echo "hello: stopped"; exit 0' INT TERM
httpd -f -p 80 -h /www &
echo "hello: listening on port 80"
wait $!
