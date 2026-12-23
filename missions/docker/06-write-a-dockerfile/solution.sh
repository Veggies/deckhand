#!/usr/bin/env bash
set -e
cd /work/menu
cat > Dockerfile <<'D'
FROM busybox:1.37
COPY . /menu/
CMD ["sh", "/menu/start.sh"]
D
docker build -q -t menu .
docker run -d -p 8080:80 menu
