#!/bin/sh
read -r query
case $query in
  'SELECT 1') echo 1 ;;
  'SELECT name, price FROM products')
    echo "db: $query" >&2
    cat /app/products.csv ;;
  *) echo "ERROR: syntax error" ;;
esac
