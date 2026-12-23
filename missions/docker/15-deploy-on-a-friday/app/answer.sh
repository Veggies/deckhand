#!/bin/sh
. /app/http.sh
. /app/checkout.sh
request

# field NAME: the value of a field in the form or the address
field() { echo "$form" | tr '&' '\n' | sed -n "s/^$1=//p" | head -n 1 | tr -cd 'a-z0-9'; }

read_order() {
  item=$(field item) quantity=$(field quantity) pay=$(field pay)
  case $item in mug) price=12 ;; shirt) price=20 ;; poster) price=8 ;; *) return 1 ;; esac
  case $quantity in ''|0*|*[!0-9]*|????*) return 1 ;; esac
  case $pay in card|invoice) ;; *) return 1 ;; esac
}

case "$method $path" in
  'GET /')
    reply '200 OK' text/html "<h1>Shop</h1>
<p>Version $(cat /app/VERSION)</p>
<ul>
<li>mug: \$12</li>
<li>shirt: \$20</li>
<li>poster: \$8</li>
</ul>" ;;
  'GET /orders')
    reply '200 OK' text/plain "$(cat "$orders")" ;;
  # The checkout page asks for the total before the customer confirms the order.
  'GET /total?'*|'POST /orders')
    case $method in GET) form=${path#*\?} ;; *) form=$body ;; esac
    if ! read_order; then
      reply '400 Bad Request' text/plain 'item, quantity and pay are needed'
    elif ! total=$(checkout); then
      echo "shop: $method ${path%%\?*} 500, $pay payment failed: $total" >&2
      reply '500 Internal Server Error' text/plain 'The payment failed.'
    elif [ "$method" = GET ]; then
      reply '200 OK' text/plain "total \$$total"
    else
      number=$(($(tail -n 1 "$orders" | cut -d ' ' -f 1) + 1))
      echo "$number $quantity $item \$$total $pay" >> "$orders"
      echo "shop: POST /orders 200, order $number saved" >&2
      reply '200 OK' text/plain "Order $number, total \$$total"
    fi ;;
  *) reply '404 Not Found' text/plain 'not found' ;;
esac
