#!/usr/bin/env bash
# Copies the finished page out of the container, so the Dockerfile no longer builds it.
set -e
cd /work/hello
docker cp hello:/www/index.html .
cat > Dockerfile <<'EOF'
FROM busybox:1.37
COPY index.html /www/index.html
COPY start.sh /start.sh
CMD ["sh", "/start.sh"]
EOF
docker build -t hello .
docker rm -f hello
docker run -d --name hello -p 80:80 hello
