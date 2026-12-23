#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
list=$(services)
html=$(page 0.4)
n=$(products_shown <<<"$html")
jq -Rcn --arg html "$html" --argjson n "$n" '
  ([inputs | split(" ") | {key: .[0], value: {state: .[1], health: .[2]}}] | from_entries) as $s
  | def up($x): $s[$x].state == "running" and ($s[$x].health == "healthy" or $s[$x].health == "-");
    def node($x): {id: $x, ok: up($x), state: (if up($x) then "up" else ($s[$x].state // "no container") end)};
    def edge($a; $b; $ok; $text): {from: $a, to: $b, ok: $ok, label: (if $ok then "" else $text end)};
    ($html | contains("<h1>Market</h1>")) as $market
  | {nodes: [{id: "you", state: "sending requests", ok: true}, node("web"), node("api"), node("db")],
     edges: [edge("you"; "web"; ($market or ($html | contains("<h1>The market is not"))); (if ($html | startswith("curl:")) then "no answer" else "other page" end)),
             edge("web"; "api"; $market; "no answer"),
             edge("api"; "db"; (up("api") and up("db")); "no answer")]}
  | if $market and $n < 26 then .nodes[1].state = "\($n) of 26 products" | .nodes[1].ok = false else . end' <<<"$list"
