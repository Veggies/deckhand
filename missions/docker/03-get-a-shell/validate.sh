#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
running=fail; page=fail
read -r pid status < <(status_container)
if [ "$status" = running ]; then
  running=pass
  [ "$(which_page "$pid")" = status ] && page=pass
fi
echo $running
echo $page
