#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
name=feedback-web-1 state='' up=false root=false page_ok=false shown=0 save=false
if read -r id found pid < <(page_container); then
  ids=$(user_ids "$pid")
  name=$found up=true
  state="up, user ID $(paste -sd, <<<"$ids")"
  grep -qx 0 <<<"$ids" && root=true
  get_page 0.4
  [ -n "$page" ] && page_ok=true
  shown=$(old_messages)
  can_save "$id" "$pid" && save=true
else
  state=$(docker inspect -f '{{.State.Status}}' "$name" 2>/dev/null)
fi
jq -cn --arg name "$name" --arg state "${state:-no container}" --arg shown "$shown" \
  --argjson up $up --argjson root $root --argjson page $page_ok --argjson save $save '
  {nodes: [{id: "you", state: "sending requests", ok: true},
     {id: $name, state: $state, ok: ($up and ($root | not))},
     {id: "messages", state: (if $up then "\($shown) of 3 shown" else "not used" end), ok: (if $up then $shown == "3" else null end)}],
   edges: [{from: "you", to: $name, ok: $page, label: (if $page then "" else "no answer" end)},
     {from: $name, to: "messages", ok: (if $up then $save else null end), label: (if $up and ($save | not) then "not saved" else "" end)}]}'
