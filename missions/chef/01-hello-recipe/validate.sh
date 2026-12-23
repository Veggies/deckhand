#!/usr/bin/env bash
# Goals 2 and 3 run the recipe in a temporary copy of the file system where both pages are missing.
# The copy is discarded, so this changes nothing on the real server.
web=/var/www/html
get() { curl -q -s -f -m 2 "$1" 2>/dev/null; }
has_text() { tr -s '[:space:]' ' ' | grep -qi 'hello, recipe'; }

rebuilt=$(timeout -k 1 10 unshare -m bash -c '
  web=$1
  mount -t tmpfs tmpfs /mnt && mkdir /mnt/upper /mnt/work /mnt/root || exit
  mount -t overlay overlay -o lowerdir=/,upperdir=/mnt/upper,workdir=/mnt/work /mnt/root || exit
  mount --rbind /proc /mnt/root/proc; mount --rbind /dev /mnt/root/dev
  rm -rf "/mnt/root$web/index.html" "/mnt/root$web/health.txt"
  chroot /mnt/root bash -c "cd /work && chef-client --local-mode hello.rb" </dev/null >/dev/null 2>&1
  tr -s "[:space:]" " " < "/mnt/root$web/index.html" | grep -qi "hello, recipe" && echo home
  [ "$(cat "/mnt/root$web/health.txt")" = ok ] && echo health
' _ "$web" 2>/dev/null)

result() { if "$@"; then echo pass; else echo fail; fi; }
goal1() { get http://localhost/ | has_text; }
goal2() { grep -qx home <<<"$rebuilt"; }
goal3() { grep -qx health <<<"$rebuilt" && [ "$(get http://localhost/health.txt)" = ok ]; }
result goal1
result goal2
result goal3
exit 0
