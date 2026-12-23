#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
cd /work/helpdesk 2>/dev/null
states=$(docker ps -a --format '{{.Label "com.docker.compose.service"}} {{.State}}' 2>/dev/null)
of() { local s; s=$(awk -v n="$1" '$1 == n { print $2; exit }' <<<"$states"); s=${s:-no container}; [ "$s" = running ] && s=up; echo "$s"; }
yes() { [ "$1" = "$2" ] && echo true || echo false; }
html=$(get "$web" 0.4)
web_up=$(of web) api_up=$(of api)
page=false; [[ $html == *'<h1>'* ]] && page=true
jq -cn --arg w "$web_up" --arg a "$api_up" --argjson page $page \
  --argjson list "$(yes "$(tickets_in <<<"$html")" 5)" \
  --argjson api "$(yes "$(get "$api" 0.3 | tickets_in)" 5)" '
  {nodes: [{id: "you", state: "sending requests", ok: true}, {id: "web", state: $w, ok: ($w == "up")}, {id: "api", state: $a, ok: ($a == "up")}],
   edges: [{from: "you", to: "web", ok: $page, label: (if $page then "" else "no answer" end)},
           {from: "you", to: "api", ok: $api, label: (if $api then "" else "no answer" end)},
           {from: "web", to: "api", ok: $list, label: (if $list then "" else "connection refused" end)}]}'
