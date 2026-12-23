#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
version=$(version_on_port_80 0.3)
ids=$(docker ps -aq | head -n 5)
# shellcheck disable=SC2086
{ [ -z "$ids" ] || docker container inspect -f '{{.Name}} {{.State.Status}}' $ids 2>/dev/null; } |
  jq -Rcn --arg v "$version" '
    [inputs | split(" ") | {id: .[0][1:], state: (if .[1] == "running" then "up" else .[1] end), ok: (if .[1] == "running" then true elif .[0] == "/shop" then false else null end)}]
    | if any(.id == "shop") then . else . + [{id: "shop", state: "no container", ok: false}] end
    | {nodes: ([{id: "customers", state: "opening the shop", ok: true},
                {id: "port 80", state: (if $v == "" then "no answer" else "shows version " + $v end), ok: ($v == "2.0")}] + .),
       edges: [{from: "customers", to: "port 80", ok: ($v == "2.0"),
                label: (if $v == "" then "no answer" elif $v == "2.0" then "" else "old version" end)}]}'
