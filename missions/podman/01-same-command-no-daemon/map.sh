#!/bin/bash
state=$(podman container inspect -f '{{.State.Status}}' monitor 2>/dev/null) || state="doesn't exist"
up=false; [ "$state" = running ] && up=true
rep=false; label="no reports"
if [ $up = true ] && podman logs --since 12s monitor 2>/dev/null | grep -q 'disk is'; then rep=true; label="every 5 seconds"; fi
jq -nc --arg s "$state" --arg l "$label" --argjson up $up --argjson rep $rep '{
  nodes: [{id:"monitor", state:$s, ok:$up}, {id:"disk reports", state:(if $rep then "arriving" else "none" end), ok:$rep}],
  edges: [{from:"monitor", to:"disk reports", ok:$rep, label:$l}]}'
