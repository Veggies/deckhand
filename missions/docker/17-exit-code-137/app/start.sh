#!/bin/sh
# Makes the sales report from /orders.csv and writes it to /reports.
log() { echo "$(date '+%H:%M:%S') $*"; }
trap 'kill $pid 2>/dev/null; log "The report was stopped."; exit 143' TERM INT

log "sales-report 2.1 is starting."
awk -f /report.awk /orders.csv > /tmp/report.txt &
pid=$!
wait $pid
code=$?
[ $code = 0 ] || exit $code
cp /tmp/report.txt "/reports/$REPORT_DATE.txt"
log "The report is finished: /reports/$REPORT_DATE.txt"
