#!/usr/bin/env bash
# The image is small, but the old container still runs.
sed '/^docker stop/,$d' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
