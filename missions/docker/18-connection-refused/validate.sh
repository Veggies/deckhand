#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
for url in "$web" "$api"; do
  [ "$(get "$url" | tickets_in)" = 5 ] && echo pass || echo fail
done
