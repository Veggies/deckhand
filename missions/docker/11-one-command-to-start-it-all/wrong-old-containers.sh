#!/usr/bin/env bash
# The file is right, but the old web container still has port 80.
sed -n "/^cat/,/^EOF/p" "$(dirname "$0")/solution.sh" > /tmp/write.sh
cd /work/shop && bash /tmp/write.sh && docker compose up -d
