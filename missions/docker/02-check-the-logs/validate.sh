#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
running=fail; live=fail
read -r pid status _ < <(orders_containers | awk '$3 == "orders"')
if [ "$status" = running ]; then
  running=pass
  [ "$(orders_mode "$pid")" = live ] && live=pass
fi
echo $running
echo $live
