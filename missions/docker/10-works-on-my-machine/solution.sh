#!/usr/bin/env bash
set -e
cd /work/prices
cat > Dockerfile <<'D'
FROM busybox:1.37
COPY . /prices/
CMD ["sh", "/prices/start.sh"]
D
docker build -q -t prices:1.1 .
docker rm -f prices
docker run -d --name prices -p 8080:80 -e CURRENCY=CAD prices:1.1
