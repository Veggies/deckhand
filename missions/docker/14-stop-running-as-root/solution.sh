#!/usr/bin/env bash
set -e
cd /work/feedback
cat > Dockerfile <<'EOF'
FROM busybox:1.37
RUN adduser -D -u 1000 app
COPY --chown=app app /app
USER app
CMD ["sh", "/app/start.sh"]
EOF
docker build -t feedback .
docker run --rm -v feedback_messages:/data busybox:1.37 chown -R 1000 /data
docker compose up -d
