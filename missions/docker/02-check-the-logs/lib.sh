# Shared by the mission scripts.
image_id=$(cat /run/deckhand/orders-id 2>/dev/null)

# One line per container that is named orders or made from the orders image,
# newest first: pid, status, name.
orders_containers() {
  local ids
  ids=$(docker ps -aq --no-trunc) || return
  [ -n "$ids" ] || return 0
  # shellcheck disable=SC2086
  docker container inspect -f '{{.Image}} {{.State.Pid}} {{.State.Status}} {{.Name}}' $ids 2>/dev/null |
    awk -v img="$image_id" '{ sub("^/", "", $4) } $1 == img || $4 == "orders" { print $2, $3, $4 }'
}

# Prints live or test, or nothing when the service in the container with this pid doesn't answer.
orders_mode() {
  [ "$1" -gt 0 ] && nsenter -t "$1" -n curl -s --noproxy '*' -m "${2:-2}" http://127.0.0.1/ 2>/dev/null |
    jq -r 'select(.service == "orders").mode' 2>/dev/null
}
