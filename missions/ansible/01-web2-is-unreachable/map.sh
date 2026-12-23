#!/usr/bin/env bash
# A full Ansible run takes too long here. This reads the addresses that Ansible would
# use and compares the SSH host key at each one with the key of the real server.
# The map is drawn every second, so the inventory is only read again when a file in
# /work or the machine's own list of names has changed.
stamp=$(find /work /etc/hosts -type f -printf '%p %s %T@\n' 2>/dev/null | md5sum)
cache=/run/deckhand/map-inventory
if [ "$(head -n 1 "$cache" 2>/dev/null)" = "$stamp" ]; then
  inv=$(tail -n +2 "$cache")
else
  inv=$(cd /work 2>/dev/null && ansible-inventory -i /work/inventory.ini --list 2>/dev/null </dev/null)
  printf '%s\n%s\n' "$stamp" "$inv" > "$cache.$$" && mv "$cache.$$" "$cache"
fi
running=$(deckhand-servers list)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

edge() { # name: prints an edge
  local n=$1 addr port key who ok=false label="no answer"
  if ! jq -e --arg n "$n" '[.[] | objects | .hosts? // [] | .[]] | index($n)' <<<"$inv" >/dev/null 2>&1; then
    label="no connection tried"
  else
    read -r addr port < <(jq -r --arg n "$n" '._meta.hostvars[$n] // {} | "\(.ansible_host // $n) \(.ansible_port // 22)"' <<<"$inv")
    key=$(timeout 0.3 ssh-keyscan -T 1 -p "$port" -t ed25519 "$addr" 2>/dev/null | awk '$2 == "ssh-ed25519" {print $3; exit}')
    if [ -n "$key" ]; then
      who=$(awk -v k="$key" '$3 == k {split($1, a, ","); print a[1]; exit}' /etc/ssh/ssh_known_hosts)
      if [ "$who" = "$n" ]; then ok=true label="answers"; else label="${who:-another server} answers"; fi
    fi
  fi
  jq -nc --arg to "$n" --arg l "$label" --argjson ok $ok '{from:"ansible",to:$to,ok:$ok,label:$l}'
}
for n in web1 web2 web3; do edge "$n" > "$tmp/$n" & done; wait

nodes='[{"id":"ansible","state":"your terminal","ok":true}]'
for n in web1 web2 web3; do
  if grep -q "^$n " <<<"$running"; then s=running ok=true; else s=stopped ok=false; fi
  nodes=$(jq -c --arg n "$n" --arg s "$s" --argjson ok $ok '. + [{id:$n,state:$s,ok:$ok}]' <<<"$nodes")
done
jq -sc --argjson nodes "$nodes" '{nodes:$nodes,edges:.}' "$tmp"/*
