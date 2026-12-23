#!/bin/sh
# PID 1 ignores Ctrl+C and `docker stop` unless it handles the signals itself.
trap 'echo "The hello page has stopped."; exit 0' INT TERM
httpd -f -p 80 -h /www &
echo "The hello page is running."
wait $!
