#!/bin/sh
# Handles one connection: reads a query and prints the result.
read -r query
case $query in
  'SELECT * FROM products') cat /data/products.txt ;;
  *) echo "ERROR: unknown query" ;;
esac
