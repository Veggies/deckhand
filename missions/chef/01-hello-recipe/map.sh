#!/usr/bin/env bash
# Prints what a visitor reaches through the web server.
code() { curl -q -s -o /dev/null -m 0.4 -w '%{http_code}' "$1"; }
word() { case $1 in 200) echo "200 OK" ;; 404) echo "404 Not Found" ;; 000) echo "no answer" ;; *) echo "status $1" ;; esac; }
home=$(code http://localhost/); health=$(code http://localhost/health.txt)
jq -n --arg home "$home" --arg health "$health" --arg hw "$(word "$home")" --arg pw "$(word "$health")" '
  ($home != "000" or $health != "000") as $up |
  {nodes: [
    {id: "visitor", state: "requesting", ok: true},
    {id: "web server", state: (if $up then "running" else "no answer" end), ok: $up},
    {id: "home page", state: (if $home == "200" then "found" else "not found" end), ok: ($home == "200")},
    {id: "health.txt", state: (if $health == "200" then "found" else "not found" end), ok: ($health == "200")}],
   edges: [
    {from: "visitor", to: "web server", ok: $up, label: (if $up then "http://localhost" else "no answer" end)},
    {from: "web server", to: "home page", ok: ($home == "200"), label: $hw},
    {from: "web server", to: "health.txt", ok: ($health == "200"), label: $pw}]}'
