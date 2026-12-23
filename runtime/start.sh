#!/usr/bin/env bash
# Starts or reattaches the mission terminal. Returns when the session ends.
. /opt/deckhand/lib.sh

for tool in tmux jq; do
  command -v $tool >/dev/null || { echo "$tool is missing from this practice image." >&2; exit 1; }
done
[ -r "$SC_JSON" ] || { echo "$SC_JSON is missing, so the mission cannot start." >&2; exit 1; }

mkdir -p "$SC_STATE" /work
chmod 755 "$SC_STATE"
chmod -R a+rX "$SC_HOME"
chmod a+x "$SC_HOME"/bin/*

has_terminfo() {
  local dir
  for dir in ~/.terminfo /etc/terminfo /lib/terminfo /usr/share/terminfo /usr/lib/terminfo; do
    [ -e "$dir/${1:0:1}/$1" ] && return 0
  done
  return 1
}
# docker exec sets TERM=xterm when the app passes nothing.
case ${TERM:-} in ''|dumb|unknown|xterm) TERM=xterm-256color ;; esac
if ! has_terminfo "$TERM"; then
  for TERM in xterm-256color xterm screen linux vt100; do has_terminfo "$TERM" && break; done
fi
export TERM

if ! tm has-session -t deckhand 2>/dev/null; then
  rm -f "$SC_STATE/result" "$SC_SOCK"
  read -r rows cols < <(stty size 2>/dev/null)
  [ "${rows:-0}" -gt 0 ] || rows=24
  [ "${cols:-0}" -gt 0 ] || cols=80
  inner=tmux-256color; has_terminfo $inner || inner=screen-256color
  unset TMUX TMUX_PANE
  if ! tm -f "$SC_HOME/tmux.conf" new-session -d -s deckhand -n shell -x "$cols" -y "$rows" -c /work \
    "exec bash $SC_HOME/shell.sh"; then
    echo "tmux could not start, so the mission terminal is not available." >&2
    exit 1
  fi
  tm set -g default-terminal "$inner"
  tm set -g default-shell "$(command -v bash)"
  tm set -g @shell_pane "$(tm display -p -t deckhand:shell '#{pane_id}')"
  # shell.sh waits for this, so the shell gets the settings above.
  tm wait-for -S ready
  tm run-shell -b "exec bash $SC_HOME/broker.sh >/dev/null 2>&1"
fi

bash "$SC_HOME/ui.sh" configure
bash "$SC_HOME/ui.sh" layout
tm attach -d -t deckhand
# tmux prints [exited] on the normal screen. Remove that line.
[ -e "$SC_STATE/result" ] && printf '\e[1A\e[2K\r'
exit 0
