#!/usr/bin/env bash
# Creates a web server with a health page and no home page, and a recipe that only describes the health page.
set -eu
mkdir -p /work
rm -rf /work/* /var/www/html /root/.cinc/local-mode-cache
mkdir -p /var/www/html
chmod 755 /var/www /var/www/html

cat > /work/hello.rb <<'EOF'
# The health page, which monitoring tools request to see whether the site is up.
file '/var/www/html/health.txt' do
  content 'ok'
end
EOF
printf ok > /var/www/html/health.txt

# Ends curl output with a new line, so the shell prompt starts on its own line.
echo 'write-out = "\n"' > /root/.curlrc

cat > /etc/nginx/sites-available/default <<'EOF'
server {
    listen 80 default_server;
    root /var/www/html;
    location / {
        try_files $uri $uri/index.html =404;
    }
}
EOF
ln -sf /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default

pkill -x nginx || true
for _ in $(seq 50); do pgrep -x nginx >/dev/null || break; sleep 0.1; done
nginx
for _ in $(seq 50); do
  [ "$(curl -q -s -m 2 http://localhost/health.txt)" = ok ] && exit 0
  sleep 0.1
done
echo "nginx did not start" >&2
exit 1
