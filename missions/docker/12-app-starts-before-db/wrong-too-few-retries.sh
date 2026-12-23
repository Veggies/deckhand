#!/usr/bin/env bash
# The database needs longer than three checks.
sed '/retries:/d' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
