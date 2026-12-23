#!/bin/sh
# Prints how full the disk is every 5 seconds.
trap 'exit 0' TERM INT
while :; do
  echo "$(date +%H:%M:%S) disk is $(df -P / | awk 'NR==2 {print $5}') full"
  sleep 5 &
  wait $!
done
