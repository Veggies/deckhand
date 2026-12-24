#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
hello_containers | head -n 4 | jq -Rcn '
  [inputs | split(" ") | {id: .[1], state: (if .[0] == "running" then "up" else .[0] end), ok: (.[0] == "running")}]
  | if length == 0 then [{id: "hello-container", state: "no container", ok: false}] else . end
  | {nodes: ., edges: []}'
