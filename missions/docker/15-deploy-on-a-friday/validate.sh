#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
checkout=fail; orders=fail; kept=fail
[ "$(get '/total?item=mug&quantity=2&pay=card')" = 'total $24' ] &&
  [ "$(get '/total?item=shirt&quantity=3&pay=invoice')" = 'total $60' ] && checkout=pass
get /orders | all_orders && orders=pass

# The next `docker compose up -d` has to keep this container, and the orders have to be in the volume.
id=$(page_container)
if [ -n "$id" ] && [ $checkout = pass ]; then
  running=$(docker inspect "$id" | jq -r '.[0].Config.Labels
    | "\(.["com.docker.compose.service"]) \(.["com.docker.compose.config-hash"])"')
  image=$(cd "$project" && docker compose config --format json 2>/dev/null |
    jq -r --arg s "${running%% *}" '.services[$s].image // empty')
  source=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Source}}{{end}}{{end}}' "$id")
  (cd "$project" && docker compose config --hash '*' 2>/dev/null) | grep -qxF "$running" &&
    [ "$(docker image inspect -f '{{.Id}}' "$image" 2>/dev/null)" = "$(docker inspect -f '{{.Image}}' "$id")" ] &&
    [ -n "$source" ] && all_orders < "$source/orders.txt" && kept=pass
fi
echo $checkout
echo $orders
echo $kept
