#!/usr/bin/env bash
# The install step was built with --no-cache, and mounts its files.
set -e
cd /work/handbook
cat > Dockerfile <<'D'
FROM busybox:1.37
RUN --mount=type=bind,source=install.sh,target=/tmp/i/install.sh --mount=type=bind,source=packages.txt,target=/tmp/i/packages.txt sh /tmp/i/install.sh
COPY . /handbook/
CMD ["sh", "/handbook/start.sh"]
D
docker build -q --no-cache -t handbook .
