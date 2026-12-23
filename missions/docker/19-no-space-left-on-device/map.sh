#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
state() { local s; s=$(docker inspect -f '{{.State.Status}}' "$1" 2>/dev/null || echo "no container"); [ "$s" = running ] && s=up; echo "$s"; }
b=$(state bookings) s=$(state scanner) free=$(free_mb)
save=false; answer=$(health 0.3); [ "$answer" = ok ] && save=true
jq -cn --arg b "$b" --arg s "$s" --argjson free "$free" --argjson save $save --argjson up "$([ -n "$answer" ] && echo true || echo false)" '
  {nodes: [{id: "you", state: "sending requests", ok: true}, {id: "bookings", state: $b, ok: ($b == "up")},
           {id: "scanner", state: $s, ok: ($s == "up")}, {id: "disk", state: "\($free) MB free", ok: ($free > 0)}],
   edges: [{from: "you", to: "bookings", ok: $up, label: (if $up then "" else "no answer" end)},
           {from: "bookings", to: "disk", ok: $save, label: (if $save then "" else "can not save" end)},
           {from: "scanner", to: "disk", label: ""}]}'
