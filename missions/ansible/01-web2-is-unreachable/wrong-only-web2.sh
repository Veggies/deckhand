#!/usr/bin/env bash
sed -i 's/^web2 .*/web2 ansible_host=10.20.0.12/' /work/inventory.ini
