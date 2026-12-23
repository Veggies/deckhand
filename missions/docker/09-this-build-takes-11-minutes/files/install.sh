#!/bin/sh
# Installs the packages that are listed in packages.txt.
cd "$(dirname "$0")" || exit 1
mkdir -p /packages
while read -r name version; do
  echo "Installing $name $version"
  sleep 4 # Takes the place of a long download.
  echo "$version" > "/packages/$name"
done < packages.txt
echo "Installed $(ls /packages | wc -l) packages"
