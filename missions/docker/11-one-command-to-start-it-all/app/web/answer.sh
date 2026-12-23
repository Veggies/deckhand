#!/bin/sh
. /app/http.sh
request
if [ "$path" != / ]; then
  reply '404 Not Found' text/html '<h1>Page not found</h1>'
  exit
fi
api=http://${API_HOST:-localhost}:8080/products
if products=$(wget -qO- -T 2 "$api" 2>/tmp/error.$$); then
  echo "web: GET / 200" >&2
  list=$(echo "$products" | sed 's|\(.*\),\(.*\)|<li>\1: $\2</li>|')
  reply '200 OK' text/html "<h1>Shop</h1>
<ul>
$list
</ul>"
else
  error=$(head -n 1 /tmp/error.$$)
  echo "web: GET / 502, $api: ${error#wget: }" >&2
  case $error in
    *HTTP/*) text='The shop has no products to show, because the api returned an error.' ;;
    *) text='The shop has no products to show, because the api does not answer.' ;;
  esac
  reply '502 Bad Gateway' text/html "<h1>Shop</h1>
<p>$text</p>"
fi
rm -f /tmp/error.$$
