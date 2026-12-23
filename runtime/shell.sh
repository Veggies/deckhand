#!/usr/bin/env bash
# The shell pane. Runs as root and starts the player's bash as the mission user.
. /opt/deckhand/lib.sh
tm wait-for ready
export TERM=$(tm show -gv default-terminal)
unset TMUX TMUX_PANE
DECKHAND_PROMPT=$(mission '.id'); export DECKHAND_PROMPT
user=$(mission '.user // "root"')

entry=$(grep "^$user:" /etc/passwd)
if [ -z "$entry" ]; then
  echo "The user $user from mission.json does not exist in this image, so the shell runs as root."
  user=root entry=$(grep '^root:' /etc/passwd)
fi
IFS=: read -r _ _ uid gid _ home _ <<<"$entry"
export HOME=$home USER=$user LOGNAME=$user SHELL=$(command -v bash)
if [ "$uid" != 0 ] && [ -d "/run/user/$uid" ]; then export XDG_RUNTIME_DIR=/run/user/$uid; fi

player() {
  local run=(bash --rcfile "$SC_HOME/bashrc" -i)
  if [ "$user" = root ]; then "${run[@]}"
  elif chroot --help 2>&1 | grep -q skip-chdir; then
    # GNU coreutils. Fedora images have no su, runuser or setpriv.
    chroot --userspec "$uid:$gid" --groups "$(id -G "$user" | tr " " ,)" --skip-chdir / "${run[@]}"
  else
    # BusyBox su keeps the terminal session, so job control works.
    su -s "$SHELL" "$user" -c "exec ${run[*]}"
  fi
}

while :; do
  cd /work 2>/dev/null || cd /
  began=$SECONDS
  player
  [ -e "$SC_STATE/result" ] && exit 0
  echo "The shell closed, so Deckhand started a new one. Type quit to leave the mission."
  [ $(( SECONDS - began )) -lt 1 ] && sleep 1
done
