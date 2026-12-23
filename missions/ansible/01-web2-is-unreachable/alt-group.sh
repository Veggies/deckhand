#!/usr/bin/env bash
# The whole file rewritten with a group.
cat > /work/inventory.ini <<'T'
[web]
web1 ansible_host=10.20.0.11
web2 ansible_host=10.20.0.12
web3 ansible_host=10.20.0.13
T
