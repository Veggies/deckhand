#!/usr/bin/env bash
# The check is a shell command, failures in the first 30 seconds don't count, and everything starts again.
set -e
cd /work/shop
docker compose down
sed 's/test: .*/test: db-ready || exit 1/; s/retries: 15/start_period: 30s/' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
