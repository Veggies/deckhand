#!/bin/sh
if tickets=$(wget -q -T 2 -O - "$API_URL/tickets.json" 2>/tmp/error); then
  printf 'Content-Type: text/html\r\n\r\n<h1>Open tickets</h1>\n<ul>\n'
  echo "$tickets" | sed -n 's/.*"id": \([0-9]*\), "subject": "\(.*\)".*/<li>#\1 \2<\/li>/p'
  echo '</ul>'
else
  error=$(cat /tmp/error)
  echo "ERROR GET $API_URL/tickets.json: $error" > /proc/1/fd/1
  printf 'Status: 502 Bad Gateway\r\nContent-Type: text/html\r\n\r\n<h1>The ticket list is not available</h1>\n'
  echo "<p>$error</p>"
fi
