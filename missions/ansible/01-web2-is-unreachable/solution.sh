#!/usr/bin/env bash
set -eu
cd /work
sed -i 's/^web2 .*/web2 ansible_host=10.20.0.12/' inventory.ini
echo 'web3 ansible_host=10.20.0.13' >> inventory.ini
