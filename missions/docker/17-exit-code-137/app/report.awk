# Columns: order number, product, quantity, price in cents.
function log_line(text) {
  "date +%H:%M:%S" | getline now
  close("date +%H:%M:%S")
  print now " " text > "/dev/stderr"
}
BEGIN { FS = ","; step = 40000 }
{ product[NR] = $2; quantity[NR] = $3; price[NR] = $4 }
NR % step == 0 { log_line("Loaded " NR " orders."); system("sleep 1") }
END {
  log_line("Adding up " NR " orders.")
  system("sleep 3")
  for (i = 1; i <= NR; i++) {
    sold[product[i]] += quantity[i]
    total += quantity[i] * price[i]
  }
  print "Orders: " NR
  for (p in sold) print p ": " sold[p] " sold" | "sort"
  close("sort")
  printf "Total: $%.2f\n", total / 100
}
