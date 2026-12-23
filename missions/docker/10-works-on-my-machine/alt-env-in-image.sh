#!/usr/bin/env bash
# The setting is in the image, and the container has another name.
set -e
cd /work/prices
cat > Dockerfile <<'D'
FROM busybox:1.37
ENV CURRENCY=CAD
COPY start.sh header.html prices.csv /app/
CMD ["sh", "/app/start.sh"]
D
docker build -q -t prices:1.1 .
docker rm prices
docker run -d --name price-list -p 8080:80 prices:1.1
