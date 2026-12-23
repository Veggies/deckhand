#!/usr/bin/env bash
# Goes back to 1.5, which charges too little.
sed 's/1\.4/1.5/' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
