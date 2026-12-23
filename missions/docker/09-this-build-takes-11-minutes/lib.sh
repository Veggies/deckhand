# Shared by the mission scripts.
project=/work/handbook

is_handbook() { grep -q 'Team handbook'; }

# Builds a copy of the project in which every page was changed, and prints:
#   cached   the build works and used the saved result of the install step
#   repeats  the build runs the install step again
#   failed   the build doesn't work
# The change is different each time, so the pages themselves are never in the cache.
# The build creates no image. It stops as soon as the install step prints something.
# It gives up 12 seconds after the script started.
build_after_change() {
  local tmp pid result="" page stamp
  tmp=$(mktemp -d)
  stamp="$EPOCHREALTIME $RANDOM"
  if cp -a "$project" "$tmp/project" 2>/dev/null && [ -d "$tmp/project/pages" ]; then
    find "$tmp/project/pages" -type f | while IFS= read -r page; do echo "<!-- $stamp -->" >> "$page"; done
    docker build --progress=plain -o type=cacheonly "$tmp/project" >"$tmp/log" 2>&1 &
    pid=$!
    while [ $SECONDS -lt 12 ]; do
      # A line of output has the step number and the time before the text. The step itself doesn't.
      grep -qE '^#[0-9]+ [0-9.]+ Installing ' "$tmp/log" && { result=repeats; break; }
      kill -0 $pid 2>/dev/null || break
      sleep .2
    done
    if [ -z "$result" ] && kill -0 $pid 2>/dev/null; then result=repeats; fi # Too slow.
    if [ -n "$result" ]; then kill $pid 2>/dev/null; wait $pid 2>/dev/null
    elif wait $pid && ! grep -qE '^#[0-9]+ [0-9.]+ Installing ' "$tmp/log"; then result=cached
    elif grep -qE '^#[0-9]+ [0-9.]+ Installing ' "$tmp/log"; then result=repeats
    fi
  fi
  rm -rf "$tmp"
  echo "${result:-failed}" | tee /run/deckhand/install-step # map.sh shows the last result.
}

# Starts a container from the handbook image, requests the page from inside its
# network, and removes the container again.
image_works() {
  local c pid i ok=1
  c=$(timeout 4 docker run -d --pull never --network none handbook 2>/dev/null)
  [ -n "$c" ] || return 1
  for i in 1 2 3 4 5 6; do
    pid=$(docker inspect -f '{{.State.Pid}}' "$c" 2>/dev/null)
    [ "${pid:-0}" -gt 0 ] || break
    nsenter -t "$pid" -n curl -s --noproxy '*' -m 1 http://127.0.0.1/ 2>/dev/null | is_handbook && { ok=0; break; }
    sleep .3
  done
  docker rm -f -v "$c" >/dev/null 2>&1
  return $ok
}
