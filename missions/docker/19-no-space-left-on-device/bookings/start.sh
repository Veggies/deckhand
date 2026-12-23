#!/bin/sh
# Each booking is a file in /data.
trap 'kill $!; echo "Bookings has stopped."; exit 0' TERM INT
echo "Bookings 5.1 is starting. Found $(ls /data | grep -c '^booking-') bookings in /data."
httpd -f -p 80 -h /www &
echo "Bookings is ready on port 80."
wait $!
