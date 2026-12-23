# Shared by the mission scripts.
project=/work/shop

# containers ROLE: one line per container made from the image shop-ROLE, running ones first:
# status, name, Compose service or "-", Compose configuration hash or "-".
containers() {
  local ids want
  want=$(cat "/run/deckhand/shop-$1-id" 2>/dev/null)
  ids=$(docker ps -aq --no-trunc)
  [ -n "$ids" ] || return 0
  # shellcheck disable=SC2086
  docker inspect $ids 2>/dev/null | jq -r --arg want "$want" '
    [.[] | select(.Image == $want)] | sort_by(.State.Status != "running")[]
    | [.State.Status, .Name[1:],
       (.Config.Labels["com.docker.compose.service"] // "-"),
       (.Config.Labels["com.docker.compose.config-hash"] // "-")] | join(" ")'
}

# Requests the shop page and sets $code and $page.
get_page() {
  page=$(curl -s --noproxy '*' -m "${1:-4}" -w '\n%{http_code}' http://127.0.0.1/ 2>/dev/null)
  code=${page##*$'\n'}
  page=${page%$'\n'*}
}
lists_products() { [ "$code" = 200 ] && grep -q Mug <<<"$page" && grep -q Poster <<<"$page"; }
