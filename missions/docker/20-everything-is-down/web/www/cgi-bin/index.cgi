#!/bin/sh
if products=$(wget -q -T 2 -O - "$API_URL/cgi-bin/products" 2>/tmp/error); then
  printf 'Content-Type: text/html\r\n\r\n<h1>Market</h1>\n'
  echo "<p>$(($(echo "$products" | wc -l) - 1)) products</p>"
  echo "<ul>"
  echo "$products" | sed 1d | while IFS=, read -r product price; do echo "<li>$product: \$$price</li>"; done
  echo "</ul>"
else
  error=$(sed 's/^wget: //' /tmp/error)
  echo "ERROR GET $API_URL/cgi-bin/products: $error" > /proc/1/fd/1
  printf 'Status: 502 Bad Gateway\r\nContent-Type: text/html\r\n\r\n<h1>The market is not available</h1>\n'
  echo "<p>$error</p>"
fi
