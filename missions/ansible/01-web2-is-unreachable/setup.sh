#!/usr/bin/env bash
# Three running servers. The inventory has web2's old address and does not have web3.
set -eu
deckhand-servers reset web1 web2 web3
rm -rf /root/.ansible /root/.ansible.cfg
# Docker mounts /etc/hosts, so it can be rewritten but not replaced.
hosts=$(grep -v '10\.20\.0\.' /etc/hosts || true)
printf '%s\n' "$hosts" > /etc/hosts
mkdir -p /work
# Empty the folder instead of removing it, because the player's shell is in it.
find /work -mindepth 1 -delete
cat > /work/servers.txt <<'T'
The team's server list. Last updated on 15 December.

NAME   ADDRESS      NOTES
web1   10.20.0.11
web2   10.20.0.12   Moved on 8 December. The old address was 10.20.0.22.
web3   10.20.0.13   Added on 15 December.
T
cat > /work/inventory.ini <<'T'
# The servers that Ansible manages.
web1 ansible_host=10.20.0.11
web2 ansible_host=10.20.0.22
T
