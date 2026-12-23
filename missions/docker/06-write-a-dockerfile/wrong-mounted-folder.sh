#!/usr/bin/env bash
# The page answers, but there is no menu image.
docker run -d -p 8080:80 -v /work/menu:/menu busybox:1.37 sh /menu/start.sh
