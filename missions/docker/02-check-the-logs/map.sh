#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
orders_containers | head -n 4 | while read -r pid status name; do
  ok=false label="no answer"
  if [ "$status" = running ]; then
    status=up
    case $(orders_mode "$pid" 0.2) in
      live) ok=true label= ;;
      test) label="test orders only" ;;
    esac
  fi
  echo "$name|$status|$ok|$label"
done | jq -Rcn '
  [inputs | split("|") | {id: .[0], state: .[1], ok: (.[2] == "true"), label: .[3]}]
  | if length == 0 then [{id: "orders", state: "no container", ok: false, label: "no answer"}] else . end
  # Once one of them works, the other containers are not used.
  | if any(.ok) then map(if .ok then . else .ok = null end) else . end
  | {nodes: ([{id: "customers", state: "placing orders", ok: true}] + map(del(.label))),
     edges: map(select(.ok != null) | {from: "customers", to: .id, ok, label})}'
