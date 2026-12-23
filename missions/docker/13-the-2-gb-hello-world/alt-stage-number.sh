#!/usr/bin/env bash
# The stage has no name, the whole folder is copied, and the server starts without the script.
set -e
cd /work/hello
cat > Dockerfile <<'EOF'
from build-tools:1.4
copy . /src
run build-page /src/page.txt /out/index.html

from busybox:1.37
copy --from=0 /out/ /site/
expose 80
cmd ["httpd", "-f", "-h", "/site"]
EOF
docker build -t hello:latest .
docker rm -f hello
docker run -d --name page --restart always -p 80:80 hello
