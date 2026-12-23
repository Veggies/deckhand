# Shared by the mission scripts.
project=/work/shop
get() { curl -s --noproxy '*' -m "${2:-3}" "http://127.0.0.1$1" 2>/dev/null; }

# The running container that has port 80 of the server.
page_container() { docker ps -q --no-trunc --filter publish=80/tcp | head -n 1; }

# all_orders: reads a list of orders and succeeds if it has all 8 of them once.
all_orders() {
  sort | awk '
    { count[$0]++ }
    END {
      split("1001 1 mug $12 card|1002 2 poster $16 card|1003 1 shirt $20 invoice|1004 4 mug $48 card|" \
        "1005 1 poster $8 card|1006 2 shirt $40 invoice|1007 3 poster $24 invoice|1008 2 mug $24 invoice", want, "|")
      for (i = 1; i <= 8; i++) if (count[want[i]] != 1) exit 1
    }'
}
