#!/usr/bin/env bash
set -e
cd /work/hello
cat > Dockerfile <<'EOF'
FROM build-tools:1.4 AS build
COPY page.txt /src/page.txt
RUN build-page /src/page.txt /www/index.html

FROM busybox:1.37
COPY --from=build /www /www
COPY start.sh /start.sh
CMD ["sh", "/start.sh"]
EOF
docker build -t hello .
docker stop hello
docker rm hello
docker run -d --name hello -p 80:80 hello
