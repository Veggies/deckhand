#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
page_containers | head -n 4 | while read -r pid status name; do
  ok=false
  if [ "$status" = running ]; then
    status=up
    page_answers "$pid" 0.2 && ok=true
  fi
  echo "$name $status $ok"
done | jq -Rcn '
  [inputs | split(" ") | {id: .[0], state: .[1], ok: (.[2] == "true")}]
  | if length == 0 then [{id: "hello-page", state: "no container", ok: false}] else . end
  | {nodes: ([{id: "you", state: "sending requests", ok: true}] + .),
     edges: map({from: "you", to: .id, ok, label: (if .ok then "" else "no answer" end)})}'
