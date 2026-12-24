# Practice image for the Docker track. It runs its own Docker daemon.

# hello-container: the inner image for mission 1, packed as a tar that `docker load` accepts.
FROM busybox:1.37.0-musl@sha256:ab3c17bffe320906cb217e1ef8d840a2c188a4a133b53216f6f10acb6360981d AS hello-container
ARG TARGETARCH
ENV TARGETARCH=$TARGETARCH
COPY --chmod=755 hello-container/ /src/
RUN sh /src/pack.sh "$TARGETARCH" hello-container:latest

# busybox, the base image that missions build from. Packed the same way.
FROM hello-container AS busybox
RUN sh /src/pack.sh "$TARGETARCH" busybox:1.37

FROM docker:29.10.2-dind@sha256:2e5afaf0dca61bfd7da2939d4d446772b9fdcd2f9da0d18a4613d4a454dfb30c
RUN apk add --no-cache bash curl jq less nano ncurses-terminfo-base tmux
COPY --from=hello-container /out/hello-container.tar /opt/images/
COPY --from=busybox /out/busybox.tar /opt/images/
COPY --chmod=755 deckhand-ready deckhand-reset /usr/local/bin/
# The daemon listens only on the local socket. With no TCP port, it needs no certificates,
# and nothing outside this container can reach it.
ENV EDITOR=nano DOCKER_TLS_CERTDIR= DOCKER_CLI_HINTS=false
CMD ["dockerd", "--host=unix:///var/run/docker.sock"]
