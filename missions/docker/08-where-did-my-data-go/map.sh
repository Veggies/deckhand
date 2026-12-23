#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
name=$(on_port); html=$(page 0.4); n=0
[ -n "$html" ] && n=$(count_entries <<<"$html")
jq -n --arg name "$name" --arg html "$html" --argjson n "$n" --argjson total "$total" '
  ($html != "") as $up
  | (if $name == "" then "guestbook" else $name end) as $id
  | {nodes: [{id: "you", state: "sending requests", ok: true},
             {id: $id, state: (if $name == "" then "not running" else "up" end), ok: $up},
             {id: "old entries", state: "\($n) of \($total)", ok: ($n == $total)}],
     edges: [{from: "you", to: $id, ok: $up, label: (if $up then "port 8080" else "no answer" end)},
             {from: $id, to: "old entries", ok: ($n == $total), label: (if $n == $total then "" else "not shown" end)}]}'
