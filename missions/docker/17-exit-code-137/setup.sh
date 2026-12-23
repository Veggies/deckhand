#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
docker build -q -t sales-report:2.1 /mission/app >/dev/null
mkdir -p /work/sales/reports
cd /work/sales
cp /mission/compose.yaml .
awk -v rows=220000 -f /mission/orders.awk > orders.csv
docker compose up -d >/dev/null 2>&1
# What the report must say, and what it said on the days before. This is the same program without the pauses.
sed -e '/log_line("/d' -e '/system(/d' /mission/app/report.awk > /tmp/report.awk
awk -f /tmp/report.awk orders.csv > /run/deckhand/expected-report
for day in 18:51400 19:54900 20:62300; do
  head -n "${day#*:}" orders.csv > /tmp/day.csv
  awk -f /tmp/report.awk /tmp/day.csv > "reports/2026-12-${day%:*}.txt"
done
rm /tmp/day.csv /tmp/report.awk
docker wait sales-report >/dev/null
