#!/bin/bash
# Imports any inner image that is missing for the current user. setup.sh can call it too.
set -eu
podman image exists localhost/disk-monitor:1.0 ||
  podman import -q -c 'CMD ["/usr/local/bin/monitor"]' -c 'ENV PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin' \
    /usr/local/share/deckhand-images/disk-monitor.tar localhost/disk-monitor:1.0 >/dev/null
