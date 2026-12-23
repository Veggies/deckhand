# The Podman practice image. Debian is the base because it has rootless tools now
# and systemd packages if a later mission needs them.
FROM busybox:1.37@sha256:5b0da975d434fb4475a57a353c505122dffbe8b066b7414a3a4391e20bc41028 AS busybox

# Pack the files of each inner image into a tar. The entrypoint imports it, so no internet is needed.
FROM debian:13-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS inner
COPY --from=busybox / /rootfs/
COPY disk-monitor/monitor.sh /rootfs/usr/local/bin/monitor
RUN chmod 755 /rootfs/usr/local/bin/monitor && mkdir /out && tar -C /rootfs -cf /out/disk-monitor.tar .

FROM debian:13-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      'podman=5.4.*' 'crun=1.21-*' 'netavark=1.14.*' aardvark-dns nftables \
      uidmap passt catatonit \
      bash tmux jq less ncurses-base procps iproute2 curl ca-certificates nano vim-tiny \
 && rm -rf /var/lib/apt/lists/* /var/cache/apt/* /var/log/* /usr/share/doc/*

# A normal user for rootless missions. useradd also gives it ranges in /etc/subuid and /etc/subgid.
RUN useradd -m -u 1000 -s /bin/bash dev \
 && install -d -o dev -g dev /home/dev/.local /home/dev/.local/share /home/dev/.local/share/containers

COPY containers.conf storage.conf /etc/containers/
COPY --from=inner /out/ /usr/local/share/deckhand-images/
COPY entrypoint.sh /usr/local/bin/deckhand-entrypoint
COPY deckhand-ready /usr/local/bin/deckhand-ready
COPY load-images.sh /usr/local/bin/deckhand-load-images
RUN chmod 755 /usr/local/bin/deckhand-entrypoint /usr/local/bin/deckhand-ready /usr/local/bin/deckhand-load-images

ENV LANG=C.UTF-8
# The overlay driver can't use a folder that is itself on overlayfs, so both stores are volumes.
VOLUME ["/var/lib/containers", "/home/dev/.local/share/containers"]
ENTRYPOINT ["/usr/bin/catatonit", "--", "/usr/local/bin/deckhand-entrypoint"]
