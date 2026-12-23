# Shared by the mission scripts.
limit=10000000  # 10 MB

# The container that has port 80 of the server: ID, name and image ID.
page_container() {
  local id
  id=$(docker ps -q --no-trunc --filter publish=80/tcp | head -n 1)
  [ -n "$id" ] && docker inspect -f '{{.Id}} {{slice .Name 1}} {{.Image}}' "$id"
}
image_size() { docker image inspect -f '{{.Size}}' "$1" 2>/dev/null || echo 0; }
in_mb() { awk -v n="$1" 'BEGIN { n /= 1000000; printf (n < 10 ? "%.1f MB" : "%.0f MB"), n }'; }
page_works() {
  curl -s --noproxy '*' -m "${1:-4}" http://127.0.0.1/ 2>/dev/null | grep -q '<h1>Hello, world</h1>'
}
