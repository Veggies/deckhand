#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
page=false; page_works 0.4 && page=true
for role in app db; do
  id=$(newest $role)
  name=$role status='no container' health=none
  [ -n "$id" ] && read -r name status _ health < <(describe "$id")
  [ "$status" = running ] && { status=up; [ "$health" = none ] || status="up, $health"; }
  echo "$name|$status"
done | jq -Rcn --argjson page $page '
  [inputs | split("|")] as $c
  | ($c[0][1] | startswith("up")) as $app
  | {nodes: ([{id: "you", state: "sending requests", ok: true}]
       + [$c[] | {id: .[0], state: .[1], ok: ((.[1] | startswith("up")) and (.[1] != "up, unhealthy"))}]),
     edges: [{from: "you", to: $c[0][0], ok: $page, label: (if $page then "" else "no answer" end)},
       {from: $c[0][0], to: $c[1][0], ok: (if $app then $page else false end),
        label: (if $page then "" elif $app then "no answer" else "not connected" end)}]}'
