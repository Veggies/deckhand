#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
byname=fail; answers=fail; data=fail
host=$(docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' api 2>/dev/null | sed -n 's/^DB_HOST=//p')
# An IP address isn't a name, and localhost is the api container itself.
if [ -n "$host" ] && [ "$host" != localhost ] && ! [[ $host =~ ^[0-9.]+$|: ]]; then
  timeout 5 docker exec api sh -c 'echo "SELECT * FROM products" | nc -w 2 "$DB_HOST" 5432' 2>/dev/null |
    has_products && byname=pass
fi
request | has_products && answers=pass
docker exec db cat /data/products.txt 2>/dev/null | has_products && data=pass
echo $byname
echo $answers
echo $data
