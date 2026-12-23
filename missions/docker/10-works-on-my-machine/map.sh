#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
prod=false; dev=false
name=$(on_port 8080); name=${name:-prices}
page 8080 0.3 | is_price_list && prod=true
page 8081 0.3 | is_price_list && dev=true
jq -n --arg name "$name" --arg s "$(state "$name")" --arg ds "$(state prices-dev)" --argjson prod $prod --argjson dev $dev '
  def text($ok; $port): if $ok then "port \($port)" else "no price list" end;
  {nodes: [{id: "you", state: "sending requests", ok: true},
           {id: $name, state: $s, ok: $prod},
           {id: "prices-dev", state: $ds, ok: $dev}],
   edges: [{from: "you", to: $name, ok: $prod, label: text($prod; 8080)},
           {from: "you", to: "prices-dev", ok: $dev, label: text($dev; 8081)}]}'
