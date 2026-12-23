#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
version=fail; entries=fail; volume=fail
name=$(on_port)
if [ -n "$name" ]; then
  html=$(page)
  image=$(docker inspect -f '{{.Image}}' "$name")
  [ -n "$html" ] && [ "$image" = "$(docker image inspect -f '{{.Id}}' guestbook:2.0 2>/dev/null)" ] && version=pass
  [ "$(count_entries <<<"$html")" = "$total" ] && entries=pass
  # Docker names a volume with 64 hexadecimal digits when the player gave it no name.
  # The next container would not get that volume again.
  while read -r source; do
    [ "$(cat "$source/entries.txt" 2>/dev/null | count_entries)" = "$total" ] && volume=pass
  done < <(docker inspect "$name" | jq -r '.[0].Mounts[]
      | select(.Type == "volume" and (.Destination | rtrimstr("/")) == "/data"
               and (.Name | test("^[0-9a-f]{64}$") | not)) | .Source')
fi
echo $version
echo $entries
echo $volume
