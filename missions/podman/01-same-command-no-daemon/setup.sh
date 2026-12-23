#!/bin/bash
# Resets the server: no containers, one image, and a start script written for Docker.
set -eu
mkdir -p /work
find /work -mindepth 1 -delete

# Undo fixes that made a docker command available.
rm -f /usr/local/bin/docker /usr/local/sbin/docker /usr/bin/docker
for f in /root/.bashrc /root/.bash_aliases /root/.profile; do
  if [ -f "$f" ]; then sed -i '/alias docker=/d' "$f"; fi
done

podman rm -a -f -t 0 >/dev/null
podman rmi -a -f >/dev/null
deckhand-load-images

cat > /work/start.sh <<'S'
#!/bin/bash
# Starts the disk monitor.
docker run -d --name monitor disk-monitor:1.0
S
chmod 755 /work/start.sh
