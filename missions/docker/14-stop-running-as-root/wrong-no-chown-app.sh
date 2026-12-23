#!/usr/bin/env bash
# The volume has the right owner, but /app still belongs to root.
sed 's/ --chown=app//' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
