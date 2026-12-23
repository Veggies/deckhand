#!/usr/bin/env bash
# db has a health check, but app doesn't wait for it.
sed '/condition:/d; s/      db:$/      - db/' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh; sleep 10; cd /work/shop && docker compose up -d
