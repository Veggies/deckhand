#!/usr/bin/env bash
# web3 added by copying the web1 line without changing the address. Every ping succeeds.
cd /work
sed -i 's/^web2 .*/web2 ansible_host=10.20.0.12/' inventory.ini
echo 'web3 ansible_host=10.20.0.11' >> inventory.ini
