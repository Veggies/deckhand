#!/usr/bin/env bash
# Names only, with the addresses in /etc/hosts.
printf '10.20.0.11 web1\n10.20.0.12 web2\n10.20.0.13 web3\n' >> /etc/hosts
printf 'web[1:3]\n' > /work/inventory.ini
