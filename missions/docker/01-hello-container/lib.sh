# Shared by the mission scripts.
image_id=$(cat /run/deckhand/hello-container-id 2>/dev/null)

# One line per container made from hello-container, newest first: status, name.
hello_containers() {
  local ids
  ids=$(docker ps -aq --no-trunc) || return
  [ -n "$ids" ] || return 0
  # shellcheck disable=SC2086
  docker inspect -f '{{.Image}} {{.State.Status}} {{.Name}}' $ids 2>/dev/null |
    awk -v img="$image_id" '$1 == img { sub("^/", "", $3); print $2, $3 }'
}
