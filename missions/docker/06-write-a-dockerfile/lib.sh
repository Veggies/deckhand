# Shared by the mission scripts.

# Names of the running containers made from the menu image, one per line.
# A second build gives the image a new ID, so the name that `docker run` got counts too.
menu_containers() {
  local id ids
  id=$(docker image inspect -f '{{.Id}}' menu 2>/dev/null)
  ids=$(docker ps -q --no-trunc)
  [ -n "$ids" ] || return 0
  # shellcheck disable=SC2086
  docker inspect -f '{{.Image}} {{.Config.Image}} {{.Name}}' $ids 2>/dev/null |
    awk -v id="$id" '$1 == id || $2 == "menu" || $2 == "menu:latest" { sub("^/", "", $3); print $3 }'
}

is_menu() { grep -q 'Mushroom pasta'; }

# The page on port 8080 of the server.
port_answers() { curl -s --noproxy '*' -m "${1:-2}" http://127.0.0.1:8080/ 2>/dev/null | is_menu; }

# True if one of the menu containers publishes port 8080.
port_is_menu() {
  local c
  for c in $(menu_containers); do
    docker port "$c" 2>/dev/null | grep -q ':8080$' && return 0
  done
  return 1
}

# Starts a container from the menu image with no other options, requests the page
# from inside its network, and removes the container again.
image_works() {
  local c pid i ok=1
  c=$(timeout 6 docker run -d --pull never --network none menu 2>/dev/null)
  [ -n "$c" ] || return 1
  for i in 1 2 3 4 5 6 7 8; do
    pid=$(docker inspect -f '{{.State.Pid}}' "$c" 2>/dev/null)
    [ "${pid:-0}" -gt 0 ] || break
    nsenter -t "$pid" -n curl -s --noproxy '*' -m 1 http://127.0.0.1/ 2>/dev/null | is_menu && { ok=0; break; }
    sleep .3
  done
  docker rm -f -v "$c" >/dev/null 2>&1
  return $ok
}
