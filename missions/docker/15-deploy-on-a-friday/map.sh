#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
name=shop-web-1 state='no container' up=false card=false invoice=false count=0
id=$(page_container)
if [ -n "$id" ]; then
  up=true
  read -r name image < <(docker inspect -f '{{slice .Name 1}} {{.Config.Image}}' "$id")
  state="up, $image"
  [ "$(get '/total?item=mug&quantity=2&pay=card' 0.3)" = 'total $24' ] && card=true
  [ "$(get '/total?item=mug&quantity=2&pay=invoice' 0.3)" = 'total $24' ] && invoice=true
  count=$(get /orders 0.3 | grep -c .)
fi
jq -cn --arg name "$name" --arg state "$state" --arg count "$count" \
  --argjson up $up --argjson card $card --argjson invoice $invoice '
  {nodes: [{id: "card customers", state: "paying", ok: true}, {id: "invoice customers", state: "paying", ok: true},
     {id: $name, state: $state, ok: $up},
     {id: "orders", state: "\($count) in the list", ok: (($count | tonumber) >= 8)}],
   edges: [{from: "card customers", to: $name, ok: $card, label: (if $card then "" else "checkout fails" end)},
     {from: "invoice customers", to: $name, ok: $invoice, label: (if $invoice then "" else "checkout fails" end)},
     {from: $name, to: "orders", ok: (($count | tonumber) >= 8), label: ""}]}'
