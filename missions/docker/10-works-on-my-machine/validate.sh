#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
image=fail; container=fail; same=fail; dev=fail
image_works && image=pass
name=$(on_port 8080)
if [ -n "$name" ]; then
  # A second build gives the image a new ID, so the name that `docker run` got counts too.
  id=$(docker image inspect -f '{{.Id}}' prices:1.1 2>/dev/null)
  read -r used ref mounts < <(docker inspect -f '{{.Image}} {{.Config.Image}} {{range .Mounts}}{{.Type}},{{end}}' "$name")
  [[ ( $used = "$id" || $ref = prices:1.1 ) && $mounts != *bind* ]] && container=pass
  page 8080 | is_price_list && same=pass
fi
[ "$(state prices-dev)" = running ] && page 8081 | is_price_list && dev=pass
echo $image
echo $container
echo $same
echo $dev
