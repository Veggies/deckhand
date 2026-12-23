# Shared by the mission scripts.

# True if the page on stdin has the header and every product with the right currency.
is_price_list() {
  local text product price
  text=$(cat)
  [[ $text == *'<h1>Price list</h1>'* ]] || return 1
  while IFS=, read -r product price; do
    [[ $text == *"$product: $price CAD"* ]] || return 1
  done < /mission/files/prices.csv
}

page() { curl -s --noproxy '*' -m "${2:-2}" "http://127.0.0.1:$1/" 2>/dev/null; }

# The running container that publishes this port.
on_port() {
  local c
  for c in $(docker ps --format '{{.Names}}'); do
    docker port "$c" 2>/dev/null | grep -q ":$1\$" && { echo "$c"; return; }
  done
}

state() { docker inspect -f '{{.State.Status}}' "$1" 2>/dev/null || echo "no container"; }

# Starts a container from the prices:1.1 image without a mounted folder, requests
# the page from inside its network, and removes the container again.
image_works() {
  local c pid i ok=1
  c=$(timeout 5 docker run -d --pull never --network none -e CURRENCY=CAD prices:1.1 2>/dev/null)
  [ -n "$c" ] || return 1
  for i in 1 2 3 4 5 6; do
    pid=$(docker inspect -f '{{.State.Pid}}' "$c" 2>/dev/null)
    [ "${pid:-0}" -gt 0 ] || break
    nsenter -t "$pid" -n curl -s --noproxy '*' -m 1 http://127.0.0.1/ 2>/dev/null | is_price_list && { ok=0; break; }
    sleep .3
  done
  docker rm -f -v "$c" >/dev/null 2>&1
  return $ok
}
