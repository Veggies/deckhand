# Practice image for the Chef track.
# It contains Cinc Client, the community build of Chef Infra Client (Apache-2.0, https://cinc.sh).
FROM debian:12.15-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c

ARG TARGETARCH
ARG CINC_VERSION=19.4.46
ARG CINC_PACKAGE=19.4.46-3
ARG CINC_SHA256_AMD64=f3259e8272125cbc8dd9a8dc2b2a1decfb57d9e1e4bc51a8d4ed713d54e9739f
ARG CINC_SHA256_ARM64=320b7b61608d0aae2b76be735436a93bcd2c06d354903af549b04a337eb624d8

RUN set -eu; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        ca-certificates curl jq less nano ncurses-term nginx-light procps tini tmux vim-tiny; \
    arch=${TARGETARCH:-$(dpkg --print-architecture)}; \
    case "$arch" in \
        amd64) sha=$CINC_SHA256_AMD64 ;; \
        arm64) sha=$CINC_SHA256_ARM64 ;; \
        *) echo "no Cinc package for $arch" >&2; exit 1 ;; \
    esac; \
    curl -fsSLo /tmp/cinc.deb "https://packages.cinc.sh/files/stable/cinc/${CINC_VERSION}/debian/12/cinc_${CINC_PACKAGE}_${arch}.deb"; \
    echo "$sha  /tmp/cinc.deb" | sha256sum -c -; \
    dpkg -i /tmp/cinc.deb; \
    mkdir -p /var/lib/cinc; \
    ln -sf vim.tiny /usr/bin/vim; \
    rm -rf /tmp/cinc.deb /var/lib/apt/lists/*

COPY --chmod=644 client.rb /etc/cinc/client.rb
COPY --chmod=644 client.rb /root/.cinc/config.rb
COPY --chmod=755 deckhand-ready /usr/local/bin/deckhand-ready

ENV LANG=C.UTF-8
# tini is PID 1, so finished child processes are cleaned up.
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["sleep", "infinity"]
