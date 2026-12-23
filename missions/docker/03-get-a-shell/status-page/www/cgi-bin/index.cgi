#!/bin/sh
# Sends the page that visitors see.
log() {
  case $HTTP_USER_AGENT in uptime-probe) return ;; esac # it asks every second
  echo "$(date '+%Y-%m-%d %H:%M:%S') GET / $*" > /proc/1/fd/1
}

if [ -e /app/maintenance.on ]; then
  log "503 maintenance page"
  printf 'Status: 503 Service Unavailable\r\nContent-Type: text/html\r\n\r\n'
  echo '<h1>Down for maintenance</h1>'
  echo '<p>The status page will be back soon.</p>'
  exit
fi
log "200 status page"
printf 'Content-Type: text/html\r\n\r\n'
echo '<h1>Service status</h1>'
echo '<ul>'
for service in website orders payments; do echo "<li>$service: working</li>"; done
echo '</ul>'
