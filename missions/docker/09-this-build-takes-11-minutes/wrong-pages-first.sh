#!/usr/bin/env bash
# The files are copied separately, but the pages still come before the install step.
cd /work/handbook
cat > Dockerfile <<'D'
FROM busybox:1.37
COPY pages /handbook/pages/
COPY install.sh packages.txt start.sh /handbook/
RUN sh /handbook/install.sh
CMD ["sh", "/handbook/start.sh"]
D
docker build -q -t handbook .
