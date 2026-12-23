orders=/srv/shop/orders.txt
checkout() {
  if [ "$pay" = card ]; then
    echo "unknown card service"
    return 1
  fi
  echo $((price * quantity))
}
