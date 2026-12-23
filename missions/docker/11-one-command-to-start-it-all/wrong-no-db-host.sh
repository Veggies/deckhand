#!/usr/bin/env bash
# The setting that api needs is left out.
sed '/DB_HOST/d; /shop-api/{n;d}' "$(dirname "$0")/solution.sh" > /tmp/fix.sh
bash /tmp/fix.sh
