#!/usr/bin/env bash
# Any running container made from hello-page counts, whatever its name, ports or options.
. "$(dirname "$0")/lib.sh"
running=fail; answers=fail
while read -r pid _ _; do
  running=pass
  page_answers "$pid" 1 && { answers=pass; break; }
done < <(page_containers | awk '$2 == "running"' | head -n 10)
echo $running
echo $answers
