#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
image=false; answers=false
docker image inspect menu >/dev/null 2>&1 && image=true
name=$(menu_containers | head -n 1)
port_answers 0.3 && answers=true
jq -n --arg name "$name" --argjson image $image --argjson ok $answers '
  {nodes: [{id: "you", state: "sending requests", ok: true},
           {id: (if $name == "" then "container" else $name end),
            state: (if $name == "" then "no container" else "up" end), ok: ($name != "" and $ok)},
           {id: "menu image", state: (if $image then "ready" else "no image" end), ok: $image}]}
  | .nodes[1].id as $c
  | .edges = [{from: "you", to: $c, ok: $ok, label: (if $ok then "port 8080" else "no answer" end)},
              {from: $c, to: "menu image", ok: ($name != ""), label: ""}]'
