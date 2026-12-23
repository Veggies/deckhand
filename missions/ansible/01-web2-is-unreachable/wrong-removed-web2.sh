#!/usr/bin/env bash
# No UNREACHABLE message any more, because Ansible no longer tries web2.
sed -i '/^web2 /d' /work/inventory.ini
echo 'web3 ansible_host=10.20.0.13' >> /work/inventory.ini
