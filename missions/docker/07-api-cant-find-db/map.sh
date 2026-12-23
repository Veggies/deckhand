#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
answer=$(request 0.5); code=${answer##*$'\n'}
jq -n --arg api "$(state api)" --arg db "$(state db)" --arg code "$code" '
  ($code == "200") as $ok
  | {nodes: [{id: "you", state: "sending requests", ok: true},
             {id: "api", state: $api, ok: ($api == "running" and $ok)},
             {id: "db", state: $db, ok: ($db == "running")}],
     edges: [{from: "you", to: "api", ok: $ok,
              label: (if $ok then "port 8080" elif $code == "000" then "no answer" else "error " + $code end)},
             {from: "api", to: "db", ok: $ok, label: (if $ok then "" else "no connection" end)}]}'
