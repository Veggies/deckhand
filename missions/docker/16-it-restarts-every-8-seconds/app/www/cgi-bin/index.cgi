#!/bin/sh
printf 'Content-Type: text/html\r\n\r\n'
echo "<h1>Stockroom</h1>"
echo "<p>$(($(wc -l < /data/stock.csv) - 1)) items</p>"
echo "<ul>"
sed 1d /data/stock.csv | while IFS=, read -r item count; do echo "<li>$item: $count</li>"; done
echo "</ul>"
