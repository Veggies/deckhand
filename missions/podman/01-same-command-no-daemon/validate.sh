#!/bin/bash
# Goals: monitor is running, it uses the right image, it is printing reports now.
result() { if "$@" >/dev/null 2>&1; then echo pass; else echo fail; fi; }

running() { [ "$(podman container inspect -f '{{.State.Status}}' monitor)" = running ]; }
right_image() {
  local want
  want=$(podman image inspect -f '{{.Id}}' localhost/disk-monitor:1.0) &&
    [ "$(podman container inspect -f '{{.Image}}' monitor)" = "$want" ]
}
# The monitor prints every 5 seconds, so 12 seconds always covers one report.
reporting() { running && podman logs --since 12s monitor 2>&1 | grep -q 'disk is [0-9]*% full'; }

result running
result right_image
result reporting
exit 0
