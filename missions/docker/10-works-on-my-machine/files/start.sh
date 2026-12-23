#!/bin/sh
# Creates the price list page from header.html and prices.csv and shows it on port 80.
cd "$(dirname "$0")" || exit 1
for file in header.html prices.csv; do
  [ -r "$file" ] || { echo "ERROR can't open $PWD/$file: No such file or directory" >&2; exit 1; }
done
[ -n "$CURRENCY" ] || { echo "ERROR CURRENCY is not set" >&2; exit 1; }

mkdir -p /www
{
  cat header.html
  while IFS=, read -r product price; do
    echo "<p>$product: $price $CURRENCY</p>"
  done < prices.csv
} > /www/index.html

trap 'echo "The price list has stopped."; exit 0' INT TERM
httpd -f -p 80 -h /www &
echo "The price list is running on port 80."
wait $!
