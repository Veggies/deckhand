#!/usr/bin/env bash
set -e
cd /work/handbook
cat > Dockerfile <<'D'
FROM busybox:1.37
COPY install.sh packages.txt /handbook/
RUN sh /handbook/install.sh
COPY . /handbook/
CMD ["sh", "/handbook/start.sh"]
D
docker build -q -t handbook .
