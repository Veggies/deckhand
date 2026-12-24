#!/bin/sh
# Usage: pack.sh ARCH NAME:TAG
# Builds /out/NAME.tar without a Docker daemon: one layer, a config and a manifest.
set -eu
arch=$1 ref=$2 name=${2%%:*}
rm -rf /root-fs /img
mkdir -p /root-fs/bin /root-fs/tmp /root-fs/etc /root-fs/proc /root-fs/sys /root-fs/dev /img /out
chmod 1777 /root-fs/tmp
cp /bin/busybox /root-fs/bin/busybox
chroot /root-fs /bin/busybox --install -s /bin
cp /etc/passwd /etc/group /root-fs/etc/
if [ "$name" = hello-container ]; then
  mkdir /root-fs/www
  cp /src/index.html /root-fs/www/
  cp /src/start.sh /root-fs/start.sh
  chmod 644 /root-fs/www/index.html
  config='"Cmd":["/start.sh"],"Env":["PATH=/bin"],"ExposedPorts":{"80/tcp":{}},"WorkingDir":"/"'
else
  config='"Cmd":["sh"],"Env":["PATH=/bin"],"WorkingDir":"/"'
fi
tar -C /root-fs -cf /img/layer.tar .
sum=$(sha256sum /img/layer.tar | cut -d' ' -f1)
cat > /img/config.json <<J
{"architecture":"$arch","os":"linux","created":"2026-12-01T09:00:00Z","config":{$config},"rootfs":{"type":"layers","diff_ids":["sha256:$sum"]},"history":[{"created":"2026-12-01T09:00:00Z","created_by":"$name"}]}
J
echo '[{"Config":"config.json","RepoTags":["'"$ref"'"],"Layers":["layer.tar"]}]' > /img/manifest.json
tar -C /img -cf "/out/$name.tar" manifest.json config.json layer.tar
