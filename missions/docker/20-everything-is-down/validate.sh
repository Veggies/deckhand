#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
list=$(services)
running=pass; shown=fail; limit=fail
for name in db api web; do
  grep -qE "^$name running (healthy|-) " <<<"$list" || running=fail
done
[ "$(page | products_shown)" = 26 ] && shown=pass
for bytes in $(docker ps -q --filter label=com.docker.compose.project=market --filter label=com.docker.compose.service=db |
  xargs -r docker inspect -f '{{.HostConfig.Memory}}' 2>/dev/null); do
  [ "$bytes" -gt 0 ] && [ "$bytes" -le $((128 * 1024 * 1024)) ] && [[ $running = pass ]] && limit=pass
done
echo $running
echo $shown
echo $limit
