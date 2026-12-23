# Shared by the mission scripts.
image_id=$(cat /run/deckhand/hello-page-id 2>/dev/null)

# One line per container made from hello-page, newest first: pid, status, name.
page_containers() {
  local ids
  ids=$(docker ps -aq --no-trunc) || return
  [ -n "$ids" ] || return 0
  # shellcheck disable=SC2086
  docker inspect -f '{{.Image}} {{.State.Pid}} {{.State.Status}} {{.Name}}' $ids 2>/dev/null |
    awk -v img="$image_id" '$1 == img { sub("^/", "", $4); print $2, $3, $4 }'
}

# Requests the page from inside the network of the container with this pid.
# This works with any name, port or network the player chose.
page_answers() {
  [ "$1" -gt 0 ] && nsenter -t "$1" -n curl -s --noproxy '*' -m "${2:-2}" http://127.0.0.1/ 2>/dev/null |
    grep -q 'Hello from inside a container'
}
