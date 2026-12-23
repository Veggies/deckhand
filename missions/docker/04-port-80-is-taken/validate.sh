#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
running=fail; page=fail
[ "$(docker container inspect -f '{{.State.Status}} {{.Image}}' shop 2>/dev/null)" = "running $image_id" ] && running=pass
[ "$(version_on_port_80)" = 2.0 ] && page=pass
echo $running
echo $page
