#!/bin/sh
# Starts the handbook page on port 80.
cd "$(dirname "$0")" || exit 1
while read -r name version; do
  [ "$(cat "/packages/$name" 2>/dev/null)" = "$version" ] ||
    { echo "ERROR the package $name $version is not installed" >&2; exit 1; }
done < packages.txt
[ -f pages/index.html ] || { echo "ERROR $PWD/pages/index.html does not exist" >&2; exit 1; }
trap 'echo "The handbook has stopped."; exit 0' INT TERM
httpd -f -p 80 -h pages &
echo "The handbook is running on port 80."
wait $!
