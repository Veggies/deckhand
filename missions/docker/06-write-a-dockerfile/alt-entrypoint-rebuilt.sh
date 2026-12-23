#!/usr/bin/env bash
# ENTRYPOINT, another file name, and a second build after the container was started.
set -e
cat > /work/menu/menu.Dockerfile <<'D'
FROM busybox:1.37
WORKDIR /app
COPY index.html start.sh ./
RUN chmod +x start.sh
ENTRYPOINT ["./start.sh"]
D
docker build -q -t menu -f /work/menu/menu.Dockerfile /work/menu
docker run -d --name menu -p 8080:80 menu
echo '# v2' >> /work/menu/start.sh
docker build -q -t menu -f /work/menu/menu.Dockerfile /work/menu
