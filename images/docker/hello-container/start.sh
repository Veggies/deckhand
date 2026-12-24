#!/bin/sh
# PID 1 ignores Ctrl+C and `docker stop` unless it handles the signals itself.
trap 'echo "hello-container has stopped."; exit 0' INT TERM
httpd -f -p 80 -h /www &
echo "hello-container is running."
wait $!
