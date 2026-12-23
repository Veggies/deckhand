#!/bin/sh
. /app/http.sh
request
if [ "$path" != / ]; then
  reply '404 Not Found' text/html '<h1>Page not found</h1>'
elif rows=$(echo 'SELECT name, price FROM products' | nc -w 2 "${DB_HOST:-localhost}" 5432 2>/dev/null) && [ -n "$rows" ]; then
  echo "app: GET / 200" >&2
  reply '200 OK' text/html "<h1>Shop</h1>
<ul>
$(echo "$rows" | sed 's|\(.*\),\(.*\)|<li>\1: $\2</li>|')
</ul>"
else
  echo "app: GET / 503, the database does not answer" >&2
  reply '503 Service Unavailable' text/html '<h1>Shop</h1>
<p>The database does not answer.</p>'
fi
