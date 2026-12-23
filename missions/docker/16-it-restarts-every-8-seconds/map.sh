#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
state="no container" ok=false label="no answer"
read -r status _ < <(app_containers)
[ -n "$status" ] && state=$status
if [ -n "$(page 0.3)" ]; then ok=true label=""; state=up; fi
jq -cn --arg s "$state" --argjson ok $ok --arg l "$label" '
  {nodes: [{id: "you", state: "sending requests", ok: true}, {id: "stockroom", state: $s, ok: $ok}],
   edges: [{from: "you", to: "stockroom", ok: $ok, label: $l}]}'
