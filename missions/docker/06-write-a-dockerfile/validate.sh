#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
exists=fail; works=fail; port=fail
if docker image inspect menu >/dev/null 2>&1; then
  exists=pass
  image_works && works=pass
fi
port_is_menu && port_answers && port=pass
echo $exists
echo $works
echo $port
