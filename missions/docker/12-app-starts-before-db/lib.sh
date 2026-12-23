# Shared by the mission scripts.
project=/work/shop

# newest ROLE: the ID of the running container made from the image shop-ROLE,
# or of a stopped one if none is running.
newest() {
  local ids want
  want=$(cat "/run/deckhand/shop-$1-id" 2>/dev/null)
  ids=$(docker ps -aq --no-trunc)
  [ -n "$ids" ] || return 0
  # shellcheck disable=SC2086
  docker inspect $ids 2>/dev/null | jq -r --arg want "$want" '
    [.[] | select(.Image == $want)] | sort_by(.State.Status != "running")[0].Id // empty'
}
# describe ID: name, status, exit code and health, or "none".
describe() {
  docker inspect -f '{{slice .Name 1}} {{.State.Status}} {{.State.ExitCode}} {{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$1"
}

page_works() {
  curl -s --noproxy '*' -m "${1:-4}" http://127.0.0.1/ 2>/dev/null | grep -q Mug
}
