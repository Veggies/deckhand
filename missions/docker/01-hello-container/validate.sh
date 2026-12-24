#!/usr/bin/env bash
# Any running container made from hello-container counts, whatever its name, ports or options.
. "$(dirname "$0")/lib.sh"
if hello_containers | grep -q '^running '; then echo pass; else echo fail; fi
