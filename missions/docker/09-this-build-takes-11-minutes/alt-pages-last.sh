#!/usr/bin/env bash
# Every file has its own step, in another folder, and a page was changed and built again.
set -e
cd /work/handbook
cat > Dockerfile <<'D'
FROM busybox:1.37
WORKDIR /app
COPY packages.txt ./
COPY install.sh ./
RUN sh install.sh
COPY start.sh ./
COPY pages ./pages
CMD ["sh", "start.sh"]
D
docker build -q -t handbook .
sed -i 's/9:00/8:30/' pages/index.html
docker build -q -t handbook .
