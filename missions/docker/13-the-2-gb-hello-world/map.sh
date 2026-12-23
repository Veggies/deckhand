#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
page=false; page_works 0.4 && page=true
size=$(image_size hello)
small=false; [ "$size" -gt 0 ] && [ "$size" -lt $limit ] && small=true
if [ "$size" -gt 0 ]; then state="image, $(in_mb "$size")"; else state="no image"; fi
name=hello up=false same=false
read -r _ found image < <(page_container)
[ -n "$found" ] && { name=$found; up=true; }
[ -n "$image" ] && [ "$image" = "$(docker image inspect -f '{{.Id}}' hello 2>/dev/null)" ] && same=true
jq -cn --arg name "$name" --arg state "$state" --argjson up $up --argjson page $page --argjson small $small --argjson same $same '
  {nodes: [{id: "you", state: "sending requests", ok: true},
     {id: $name, state: (if $up then "up" else "no container" end), ok: $up},
     {id: "hello:latest", state: $state, ok: $small}],
   edges: [{from: "you", to: $name, ok: $page, label: (if $page then "" else "no answer" end)},
     {from: $name, to: "hello:latest", ok: $same, label: (if $same then "made from" else "not made from" end)}]}'
