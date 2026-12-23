#!/usr/bin/env bash
# The image works, but nothing changed in the Dockerfile. Two builds in a row are fast.
cd /work/handbook
docker build -q -t handbook .
docker build -q -t handbook .
