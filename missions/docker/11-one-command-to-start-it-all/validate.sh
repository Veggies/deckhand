#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
file=fail; started=fail; answers=fail
config=$(cd "$project" 2>/dev/null && docker compose config --format json 2>/dev/null)
[ "$(jq -r '[.services[].image | sub("^docker.io/(library/)?"; "") | sub(":latest$"; "")] | unique
  | map(select(IN("shop-web", "shop-api", "shop-db"))) | length' <<<"$config" 2>/dev/null)" = 3 ] && file=pass
if [ $file = pass ]; then
  # The running containers must match the file, so that the file can start them again.
  hashes=$(cd "$project" && docker compose config --hash '*' 2>/dev/null)
  started=pass
  for role in web api db; do
    containers $role | awk '$1 == "running" { print $3, $4 }' | grep -qxFf <(echo "$hashes") || started=fail
  done
fi
get_page
lists_products && answers=pass
echo $file
echo $started
echo $answers
