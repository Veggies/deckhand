#!/usr/bin/env bash
# The app has to answer, because a container that keeps restarting is also running now and then.
. "$(dirname "$0")/lib.sh"
running=fail
read -r pid status _ < <(orders_containers | awk '$3 == "orders"')
[ "$status" = running ] && [ -n "$(orders_mode "$pid")" ] && running=pass
echo $running
