#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
user=fail; messages=fail; saves=fail
if read -r id _ pid < <(page_container); then
  ids=$(user_ids "$pid")
  [ -n "$ids" ] && ! grep -qx 0 <<<"$ids" && user=pass
  get_page
  [ "$(old_messages)" = 3 ] && messages=pass
  # The messages have to be outside the container, so that they are kept when it is replaced.
  docker inspect "$id" | jq -e '.[0].Mounts | any(.Destination == "/data" and (.Type == "volume" or .Type == "bind"))' >/dev/null &&
    [ -n "$page" ] && can_save "$id" "$pid" && saves=pass
fi
echo $user
echo $messages
echo $saves
