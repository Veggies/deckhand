#!/usr/bin/env bash
# The page stays behind in the first stage.
sed '/--from=build/d' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
