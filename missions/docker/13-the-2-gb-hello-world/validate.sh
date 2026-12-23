#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
small=fail; built=fail; answers=fail
size=$(image_size hello)
[ "$size" -gt 0 ] && [ "$size" -lt $limit ] && small=pass

# Comments don't count.
file=$(sed '/^[[:space:]]*#/d' /work/hello/Dockerfile 2>/dev/null)
grep -qiE '^[[:space:]]*FROM[[:space:]].*build-tools' <<<"$file" &&
  grep -q "build-page" <<<"$file" && built=pass

read -r _ _ image < <(page_container)
[ -n "$image" ] && [ "$image" = "$(docker image inspect -f '{{.Id}}' hello 2>/dev/null)" ] && page_works && answers=pass
echo $small
echo $built
echo $answers
