#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
read -r pid status < <(status_container)
ok=false label="no answer"
case $status in
  '') status="no container" ;;
  running)
    status=up
    case $(which_page "$pid" 0.3) in
      status) ok=true label= ;;
      maintenance) label="maintenance page" ;;
    esac ;;
esac
jq -cn --arg state "$status" --argjson ok $ok --arg label "$label" '
  {nodes: [{id: "visitors", state: "opening the page", ok: true}, {id: "status-page", $state, $ok}],
   edges: [{from: "visitors", to: "status-page", $ok, $label}]}'
