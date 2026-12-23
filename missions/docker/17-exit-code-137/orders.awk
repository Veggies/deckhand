# Prints the orders for the mission. The numbers are the same every time.
BEGIN {
  n = split("Coffee beans,Filter paper,Espresso cups,Milk jug,Grinder,Kettle,Tea sampler,Gift card", name, ",")
  split("1450,390,1895,1275,8900,4500,1690,2500", price, ",")
  x = 7
  for (i = 1; i <= rows; i++) {
    x = (x * 16807) % 2147483647
    p = x % n + 1
    printf "%d,%s,%d,%d\n", 7300000 + i, name[p], x % 4 + 1, price[p]
  }
}
