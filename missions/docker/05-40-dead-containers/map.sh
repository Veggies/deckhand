#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
old=$(old_reports); shop=$(shop_status); invoices=$(invoices_status)
answers=false; shop_answers 0.3 && answers=true
finished=false; report_done && finished=true
jq -cn --argjson old "${old:-0}" --arg shop "$shop" --arg invoices "$invoices" --argjson answers $answers --argjson finished $finished '
  {nodes: [
     {id: "customers", state: "opening the shop", ok: true},
     {id: "shop", state: (if $shop == "" then "no container" elif $shop == "running" then "up" else $shop end), ok: $answers},
     {id: "invoices", state: (if $invoices == "" then "no container" else $invoices end), ok: (if $invoices == "" then false else null end)},
     {id: "old reports", state: "\($old) stopped", ok: ($old == 0)},
     {id: "new report", state: (if $finished then "finished" else "not run yet" end), ok: (if $finished then true else null end)}],
   edges: [{from: "customers", to: "shop", ok: $answers, label: (if $answers then "" else "no answer" end)}]}'
