#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
image=false
docker image inspect handbook >/dev/null 2>&1 && image=true
last=$(cat /run/deckhand/install-step 2>/dev/null)
jq -n --argjson image $image --arg last "$last" '
  ({cached: true, repeats: false, failed: false}[$last]) as $ok
  | {nodes: [{id: "changed page", state: "in /work/handbook", ok: true},
             {id: "install step", ok: $ok,
              state: ({cached: "not repeated", repeats: "runs again", failed: "build fails"}[$last] // "not tested yet")},
             {id: "handbook", state: (if $image then "image ready" else "no image" end), ok: $image}],
     edges: [{from: "changed page", to: "install step", ok: $ok, label: ""},
             {from: "install step", to: "handbook", ok: (if $image then $ok else false end), label: ""}]}'
