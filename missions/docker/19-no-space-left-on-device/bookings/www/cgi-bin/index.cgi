#!/bin/sh
printf 'Content-Type: text/html\r\n\r\n'
echo "<h1>Cinema bookings</h1>"
echo "<p>$(ls /data | grep -c '^booking-') bookings</p>"
