#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
read -r status code _ < <(state)
ok=false; done=false; file=missing
case $status in
  '') text="no container" ;;
  exited) text="exit code $code"; [ "$code" = 0 ] && ok=true ;;
  running) text=up; ok=true ;;
  *) text=$status ;;
esac
report_ok && { done=true; file=complete; }
jq -cn --arg t "$text" --argjson ok $ok --argjson done $done --arg f "$file" '
  {nodes: [{id: "orders.csv", state: "ready", ok: true}, {id: "sales-report", state: $t, ok: $ok}, {id: "report", state: $f, ok: $done}],
   edges: [{from: "orders.csv", to: "sales-report", ok: true, label: ""},
           {from: "sales-report", to: "report", ok: $done, label: (if $done then "" else "nothing written" end)}]}'
