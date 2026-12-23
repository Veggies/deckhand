#!/usr/bin/env bash
# Used by validate.sh. Connects to every server in the inventory with
# Ansible and prints "NAME ok HOSTNAME", "NAME unreachable" or "NAME failed" for each.
cd /work 2>/dev/null || exit 0
[ -f inventory.ini ] || exit 0
ANSIBLE_STDOUT_CALLBACK=minimal ANSIBLE_NOCOLOR=1 \
  timeout 12 ansible all -i /work/inventory.ini -f 20 -T 4 -m ansible.builtin.command -a hostname 2>/dev/null </dev/null |
  awk '/^[^ ]+ \| UNREACHABLE!/ { print $1, "unreachable"; next }
       /^[^ ]+ \| [A-Z]+ \| rc=0 >>/ { n = $1; getline; print n, "ok", $1; next }
       /^[^ ]+ \| FAILED/ { print $1, "failed" }'
exit 0
