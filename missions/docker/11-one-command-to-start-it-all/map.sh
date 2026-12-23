#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
get_page 0.4
web=false; api=false; db=false
if lists_products; then web=true; api=true; db=true
elif [ "$code" = 502 ]; then
  web=true
  grep -q 'returned an error' <<<"$page" && api=true
fi
for role in web api db; do
  read -r status name _ < <(containers $role)
  [ "$status" = running ] && status=up
  echo "${name:-$role}|${status:-no container}"
  status='' name=''
done | jq -Rcn --argjson web $web --argjson api $api --argjson db $db '
  [inputs | split("|")] as $c
  | def edge($a; $b; $ok): {from: $a, to: $b, ok: $ok, label: (if $ok then "" else "no answer" end)};
  {nodes: ([{id: "you", state: "sending requests", ok: true}]
     + [$c[] | {id: .[0], state: .[1], ok: (.[1] == "up")}]),
   edges: [edge("you"; $c[0][0]; $web), edge($c[0][0]; $c[1][0]; $api),
     (edge($c[1][0]; $c[2][0]; $db) | if $db then . else .label = "no products" end)]}'
