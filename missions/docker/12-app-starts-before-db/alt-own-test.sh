#!/usr/bin/env bash
# Checks the port with nc instead of db-ready, and app also restarts after a failure.
set -e
sed 's/\["CMD", "db-ready"\]/["CMD", "nc", "-z", "127.0.0.1", "5432"]/; s/image: shop-app/&\n    restart: on-failure/' \
  "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
