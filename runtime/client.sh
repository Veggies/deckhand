#!/usr/bin/env bash
# The player's side of every command: questions, key presses, and the request to core.sh.
. /opt/deckhand/lib.sh
verb=$1; shift
yes=0
case ${1:-} in
  '') ;;
  -y|--yes) yes=1 ;;
  *) echo "Usage: $verb$(case $verb in restart|skip|quit) echo ' [-y]' ;; esac)" >&2; exit 2 ;;
esac

color=0 cols=9999
if [ -t 1 ]; then
  color=1
  read -r _ cols < <(stty size </dev/tty 2>/dev/null)
  [ "${cols:-0}" -gt 0 ] || cols=80
fi
sc_colors $color

# as_root VERB: runs core.sh directly, or through broker.sh when the player is not root.
as_root() {
  if [ "$(id -u)" = 0 ]; then
    bash "$SC_HOME/core.sh" "$1" $color "$cols"
    return
  fi
  local id=$$$RANDOM$RANDOM out rc tries=0
  out=$SC_BUS/$id.out
  if [ ! -p "$SC_BUS/request" ]; then
    echo "$verb only works in the mission terminal." >&2; return 1
  fi
  echo "$id $1 $color $cols" >"$SC_BUS/request"
  while [ ! -e "$out" ]; do
    sleep 0.05
    tries=$((tries + 1))
    [ $tries -gt 600 ] && { echo "Deckhand didn't answer $verb." >&2; return 1; }
  done
  exec 4<"$out"
  while [ ! -e "$SC_BUS/$id.rc" ]; do cat <&4; sleep 0.05; done
  cat <&4
  exec 4<&-
  read -r rc <"$SC_BUS/$id.rc"
  return "$rc"
}

confirm() {
  local key
  [ $yes = 1 ] && return 0
  if ! { : </dev/tty; } 2>/dev/null; then echo "Type $verb -y to confirm." >&2; return 1; fi
  printf '%s (y/n) ' "$1" >/dev/tty
  while :; do
    IFS= read -rsn1 key </dev/tty || return 1
    case $key in
      [Yy]) echo y >/dev/tty; return 0 ;;
      [Nn]|$'\e'|'') echo n >/dev/tty; return 1 ;;
    esac
  done
}

# status TEXT shows a temporary line. status '' removes it.
status() { [ $color = 1 ] && printf '\r\e[K%s' "$1"; return 0; }

case $verb in
  hints|guide|solution) as_root $verb ;;
  validate)
    status 'Testing your fix...'
    # core.sh starts its output with a carriage return, which replaces the line above.
    as_root validate || exit
    { : </dev/tty; } 2>/dev/null && [ $color = 1 ] || exit 0
    # Keys typed while the test ran must not close the mission.
    while read -rsn1 -t 0.05 </dev/tty; do :; done
    echo 'Press any key to finish the mission.'
    IFS= read -rsn1 </dev/tty && as_root passed
    ;;
  restart)
    confirm "Reset the mission? You'll lose everything you changed." || exit 1
    status 'Resetting the mission...'
    as_root restart
    ;;
  skip)
    confirm "Skip this mission? You won't get XP for it and you'll lose everything you changed." || exit 1
    as_root skip
    ;;
  quit)
    confirm "Quit this mission? You'll lose everything you changed." || exit 1
    as_root quit
    ;;
esac
