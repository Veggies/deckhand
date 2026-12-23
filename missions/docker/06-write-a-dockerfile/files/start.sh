#!/bin/sh
# Starts a web server on port 80 that shows the files in the folder of this script.
cd "$(dirname "$0")" || exit 1
trap 'echo "The menu page has stopped."; exit 0' INT TERM
httpd -f -p 80 -h . &
echo "The menu page is running on port 80."
wait $!
