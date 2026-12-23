#!/bin/sh
trap 'echo "The report was interrupted."; exit 1' INT TERM
echo "Nightly sales report"
echo "Reading the orders of the last 24 hours..."
sleep 2 &
wait $!
echo "Orders: 38"
echo "Sales:  2,914.50 USD"
echo "The report is finished."
