#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
done=fail; limit=fail
report_ok && done=pass
bytes=$(file_limit); bytes=${bytes:-0}
read -r _ code memory < <(state)
# The limit is high enough if the last run finished with it, or if it holds the whole job without swap.
if [ "$bytes" -gt 0 ] && [ "$bytes" -le $max ]; then
  if [ "$bytes" -ge $((60 * 1024 * 1024)) ] || { [ "$code" = 0 ] && [ "$memory" = "$bytes" ] && report_ok; }; then limit=pass; fi
fi
echo $done
echo $limit
