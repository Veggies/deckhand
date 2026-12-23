#!/bin/sh
# Writes one file per invoice to /app/files.
mkdir -p /app/files
echo "Writing the invoices for November 2026"
n=1
while [ $n -le 24 ]; do
  id=$(printf '2026-11-%03d' $n)
  printf 'Invoice %s\nTotal: %d.50 USD\n' "$id" $((40 + n * 17 % 90)) > "/app/files/$id.txt"
  n=$((n + 1))
done
echo "Wrote 24 invoices to /app/files"
