#!/usr/bin/env bash
# Usage: watch.sh SINCE
# A container that is started with --rm is gone when validate runs, so this records it while it exists.
# Creates /run/deckhand/report-done when a container made from the report image was created with --rm,
# finished without an error and was removed.
image_id=$(cat /run/deckhand/report-id)
declare -A report # container ID: created, then finished
docker events --since "$1" --filter type=container \
  --filter event=create --filter event=die --filter event=destroy \
  --format '{{.Action}} {{.Actor.ID}} {{index .Actor.Attributes "exitCode"}}' |
  while read -r action id code; do
    case $action in
      create)
        [ "$(docker container inspect -f '{{.Image}} {{.HostConfig.AutoRemove}}' "$id" 2>/dev/null)" = "$image_id true" ] &&
          report[$id]=created ;;
      die) [ -n "${report[$id]}" ] && [ "$code" = 0 ] && report[$id]=finished ;;
      destroy) [ "${report[$id]}" = finished ] && touch /run/deckhand/report-done ;;
    esac
  done
