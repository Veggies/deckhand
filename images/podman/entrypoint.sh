#!/bin/bash
# Prepares the container for nested Podman, then stays running.
set -eu
rm -f /run/deckhand-image-ready

# Rootless Podman needs shared mounts.
mount --make-rshared /

# cgroup v2 can't give controllers to child groups while processes sit in the top group.
if [ -f /sys/fs/cgroup/cgroup.controllers ]; then
  mkdir -p /sys/fs/cgroup/init
  for _ in 1 2 3 4 5; do
    while read -r pid; do echo "$pid" > /sys/fs/cgroup/init/cgroup.procs; done < /sys/fs/cgroup/cgroup.procs 2>/dev/null || true
    sed -e 's/ / +/g' -e 's/^/+/' /sys/fs/cgroup/cgroup.controllers > /sys/fs/cgroup/cgroup.subtree_control 2>/dev/null && break
    sleep 0.1
  done
fi

install -d -m 755 /run/user
install -d -m 700 -o dev -g dev /run/user/1000

# Left over if the practice container was stopped and started again.
rm -rf /run/containers /run/crun /run/libpod /run/netns /run/user/1000/* /tmp/storage-run-*

deckhand-load-images
touch /run/deckhand-image-ready
exec sleep infinity
