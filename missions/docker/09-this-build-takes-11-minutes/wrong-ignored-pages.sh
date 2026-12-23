#!/usr/bin/env bash
# The build no longer notices changes to the pages, because the image doesn't have them.
cd /work/handbook
echo pages > .dockerignore
docker build -q -t handbook .
