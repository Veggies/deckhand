#!/usr/bin/env bash
# Usage: tools/test-mission.sh <track>/<nn>-<slug>
# Runs each fix in its own container, four at a time.
# Checks that validate fails before each fix, passes after it, and that setup resets the mission.
set -u
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")/.." || exit 1
root=$(pwd -W 2>/dev/null || pwd)
m=${1:?usage: tools/test-mission.sh track/mission}; m=${m#missions/}; m=${m%/}
track=${m%%/*}; dir="missions/$m"
[ -d "$dir" ] || { echo "no such mission: $dir"; exit 1; }
goals=$(sed -n '/^goals:/,/^[a-z]/p' "$dir/mission.yaml" | grep -c '^ *- ')
out=$(mktemp -d)
name="deckhand-test-$track-$$"
slots=${TMPDIR:-/tmp}/deckhand-test-slots; mkdir -p "$slots"
cleanup() {
  trap '' INT TERM
  # shellcheck disable=SC2046
  kill $(jobs -p) 2>/dev/null; wait 2>/dev/null
  sleep 1 # a docker run that was under way can still create its container
  docker ps -aq --filter "name=^$name-" | xargs -r docker rm -f -v >/dev/null 2>&1
  rm -rf "$out"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# All tests on this computer share 12 slots, and each container takes one.
take_slot() {
  local i pid
  while :; do
    for i in $(seq 12); do
      if mkdir "$slots/$i" 2>/dev/null; then slot=$slots/$i; echo "$BASHPID" >"$slot/pid"; return; fi
      # The test that had this slot was stopped.
      # Look twice, because a test that just ended gives its slot to another one.
      pid=$(cat "$slots/$i/pid" 2>/dev/null)
      if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
        sleep 2; [ "$(cat "$slots/$i/pid" 2>/dev/null)" = "$pid" ] && rm -rf "${slots:?}/$i"
      fi
    done
    sleep .5
  done
}

docker build -q --label deckhand=1 -t "deckhand/$track:dev" "$root/images/$track" >/dev/null || { echo "FAIL  image build"; exit 1; }

die() { echo "FAIL  $*"; docker rm -f -v "$c" >/dev/null 2>&1; exit 1; }
run() { docker exec "$c" timeout 120 bash "/mission/$1"; }
# Prints "all" when every goal passes, "some" when not, "bad" on wrong output.
validate() {
  local out rc
  out=$(docker exec "$c" timeout 15 bash /mission/validate.sh); rc=$?
  out=${out//$'\r'/}
  if [ $rc != 0 ] || [ "$(grep -cxE 'pass|fail' <<<"$out")" != "$goals" ] || [ "$(wc -l <<<"$out")" != "$goals" ]; then echo bad
  elif grep -qx fail <<<"$out"; then echo some; else echo all; fi
}
expect() { # expected, description. Retries because services need time to settle.
  local got i
  for i in 1 2 3 4 5 6; do got=$(validate); [ "$got" = "$1" ] && { echo "ok    $2"; return; }; [ "$got" = bad ] && break; sleep 2; done
  die "$2 (wanted $1, got $got)"
}

test_fix() { # number, script
  local fix=$2 t ready=0
  c="$name-$1"
  docker run -d --privileged --label deckhand=1 --name "$c" "deckhand/$track:dev" >/dev/null || die "container start"
  for _ in $(seq 120); do docker exec "$c" deckhand-ready >/dev/null 2>&1 && { ready=1; break; }; sleep .5; done
  [ $ready = 1 ] || die "deckhand-ready did not succeed in 60 seconds"
  docker exec "$c" mkdir -p /mission /run/deckhand
  docker cp "$root/$dir/." "$c:/mission/" >/dev/null || die "copy mission"
  t=$(date +%s%N); run setup.sh >/dev/null || die "setup.sh before $fix"
  echo "ok    setup.sh ($(( ($(date +%s%N)-t)/1000000 )) ms)"
  if [[ $fix == wrong-* ]]; then
    run "$fix" >/dev/null 2>&1; sleep 3
    expect some "validate still fails after $fix"
    return
  fi
  expect some "validate fails before $fix"
  t=$(date +%s%N); run map.sh | docker exec -i "$c" jq -e '.nodes and .edges' >/dev/null || die "map.sh output"
  echo "ok    map.sh ($(( ($(date +%s%N)-t)/1000000 )) ms including docker exec)"
  run "$fix" >/dev/null || die "$fix"
  expect all "validate passes after $fix"
  if [ "$fix" = solution.sh ]; then # setup must reset a mission that was already solved
    run setup.sh >/dev/null || die "setup.sh after $fix"
    expect some "setup.sh resets the mission"
  fi
}

n=0
for fix in solution.sh $(cd "$dir" && ls alt-*.sh wrong-*.sh 2>/dev/null); do
  n=$((n+1))
  while [ "$(jobs -rp | wc -l)" -ge 4 ]; do sleep .2; done
  (take_slot; trap 'rm -rf "$slot"' EXIT; test_fix $n "$fix"; docker rm -f -v "$name-$n" >/dev/null) >"$out/$(printf %02d $n)" 2>&1 &
done
wait
cat "$out"/*
grep -q '^FAIL' "$out"/* && { echo "FAIL  $m"; exit 1; }
[ "$(grep -lE '^ok .*(after|still fails)' "$out"/* | wc -l)" = $n ] || { echo "FAIL  $m: a fix has no result"; exit 1; }
echo "PASS  $m"
