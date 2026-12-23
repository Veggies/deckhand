#!/usr/bin/env bash
# The page only answers after the program has opened the stock list, so an answer means that it stays up.
. "$(dirname "$0")/lib.sh"
runs=fail; items=fail; policy=fail
html=$(page)
while read -r status restart _; do
  [ "$status" = running ] && [ -n "$html" ] || continue
  runs=pass
  case $restart in always|unless-stopped|on-failure) policy=pass ;; esac
done < <(app_containers)
[ "$(items_shown <<<"$html")" = 14 ] && items=pass
echo $runs
echo $items
echo $policy
