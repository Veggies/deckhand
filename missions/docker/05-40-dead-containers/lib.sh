# Shared by the mission scripts.
report_id=$(cat /run/deckhand/report-id 2>/dev/null)
invoices_id=$(cat /run/deckhand/invoices-id 2>/dev/null)

# Prints how many report containers are on the server and not running.
old_reports() {
  local ids
  ids=$(docker ps -aq --no-trunc) || return
  [ -n "$ids" ] || { echo 0; return; }
  # shellcheck disable=SC2086
  docker container inspect -f '{{.Image}} {{.State.Status}}' $ids 2>/dev/null |
    awk -v img="$report_id" '$1 == img && $2 != "running" { n++ } END { print n + 0 }'
}

# Prints the status of the shop container, or nothing when it doesn't exist.
shop_status() { docker container inspect -f '{{.State.Status}}' shop 2>/dev/null; }

shop_answers() {
  local pid
  pid=$(docker container inspect -f '{{.State.Pid}}' shop 2>/dev/null) || return
  [ "$pid" -gt 0 ] && nsenter -t "$pid" -n curl -s --noproxy '*' -m "${1:-2}" http://127.0.0.1:8080/ 2>/dev/null |
    grep -q 'Welcome to the shop'
}

# The files are only in the original container, so a new one with the same name doesn't count.
invoices_status() { docker container inspect -f '{{.State.Status}}' "${invoices_id:-none}" 2>/dev/null; }

report_done() { [ -e /run/deckhand/report-done ]; }
