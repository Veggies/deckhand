# Shared by the mission scripts.

# Prints the pid and status of the status-page container, or nothing when it doesn't exist.
status_container() {
  docker container inspect -f '{{.State.Pid}} {{.State.Status}}' status-page 2>/dev/null
}

# The program doesn't log requests from uptime-probe, so the map doesn't fill the log.
# Prints which page the container with this pid sends: status, maintenance or none.
which_page() {
  local page
  [ "$1" -gt 0 ] && page=$(nsenter -t "$1" -n curl -s -A uptime-probe --noproxy '*' -m "${2:-2}" http://127.0.0.1/ 2>/dev/null)
  case $page in
    *'Service status'*) echo status ;;
    *'Down for maintenance'*) echo maintenance ;;
    *) echo none ;;
  esac
}
