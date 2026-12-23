#!/usr/bin/env bash
# Builds and starts the image with Compose. The final stage starts from a stage of its own.
set -e
cd /work/hello
cat > Dockerfile <<'EOF'
FROM busybox:1.37 AS base
COPY start.sh /start.sh

FROM build-tools:1.4 AS builder
COPY page.txt .
RUN build-page page.txt index.html

FROM base
COPY --from=builder /index.html /www/index.html
CMD ["sh", "/start.sh"]
EOF
cat > compose.yaml <<'EOF'
services:
  hello:
    build: .
    image: hello
    ports: ["80:80"]
EOF
docker rm -f hello
docker compose up -d --build
