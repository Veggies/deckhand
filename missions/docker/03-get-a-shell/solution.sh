#!/usr/bin/env bash
# The same as opening a shell with -it and typing the command there.
echo 'rm maintenance.on' | docker exec -i status-page sh
