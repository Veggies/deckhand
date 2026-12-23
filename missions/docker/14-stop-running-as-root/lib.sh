# Shared by the mission scripts.
# The running container that has port 80 of the server: ID, name and process ID.
page_container() {
  local id
  id=$(docker ps -q --no-trunc --filter publish=80/tcp | head -n 1)
  [ -n "$id" ] && docker inspect -f '{{.Id}} {{slice .Name 1}} {{.State.Pid}}' "$id"
}
# User IDs of the programs in a container, given the process ID of the first one.
user_ids() {
  local group p
  group=$(cat "/proc/$1/cgroup" 2>/dev/null) || return
  for p in /proc/[0-9]*; do
    [ "$(cat "$p/cgroup" 2>/dev/null)" = "$group" ] && awk '/^Uid:/ { print $3 }' "$p/status" 2>/dev/null
  done | sort -un
}
get_page() { page=$(curl -s --noproxy '*' -m "${1:-4}" http://127.0.0.1/ 2>/dev/null); }
old_messages() {
  grep -c -e 'The new menu is great' -e 'Please add a table by the window' -e 'The soup was cold' <<<"$page"
}
# can_save ID PID: whether the user that runs the app can write its two files.
can_save() {
  local user
  user=$(awk '/^Uid:/ { u = $3 } /^Gid:/ { print u ":" $3 }' "/proc/$2/status" 2>/dev/null)
  [ -n "$user" ] && docker exec -u "$user" "$1" \
    sh -c '[ -w /data/messages.txt ] && [ -w /app/page.html ]' 2>/dev/null
}
