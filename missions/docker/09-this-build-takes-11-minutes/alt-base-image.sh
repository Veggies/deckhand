#!/usr/bin/env bash
# The packages are in an image of their own.
set -e
cd /work/handbook
printf 'FROM busybox:1.37\nCOPY install.sh packages.txt /handbook/\nRUN sh /handbook/install.sh\n' > base.Dockerfile
printf 'FROM handbook-base\nCOPY . /handbook/\nCMD ["sh", "/handbook/start.sh"]\n' > Dockerfile
docker build -q -t handbook-base -f base.Dockerfile .
docker build -q -t handbook .
