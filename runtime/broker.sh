#!/usr/bin/env bash
# Runs core.sh as root for mission users who are not root. See README.md.
. /opt/deckhand/lib.sh
rm -rf "$SC_BUS"
mkdir -m 755 "$SC_BUS"
mkfifo -m 622 "$SC_BUS/request"
chmod 622 "$SC_BUS/request"
exec 3<>"$SC_BUS/request"
while :; do
  read -r id verb color cols extra <&3 || continue
  [[ $id =~ ^[0-9]{1,20}$ && $color =~ ^[01]$ && $cols =~ ^[0-9]{1,4}$ && -z $extra ]] || continue
  case $verb in hints|guide|solution|validate|restart|passed|skip|quit) ;; *) continue ;; esac
  [ -e "$SC_BUS/$id.out" ] && continue
  find "$SC_BUS" -name '*.*' -mmin +10 -exec rm -f {} + 2>/dev/null
  bash "$SC_HOME/core.sh" "$verb" "$color" "$cols" >"$SC_BUS/$id.out" 2>&1 3>&- </dev/null
  echo $? >"$SC_BUS/$id.tmp"
  mv "$SC_BUS/$id.tmp" "$SC_BUS/$id.rc"
done
