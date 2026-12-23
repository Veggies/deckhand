# Shared by the mission scripts.
image_id=$(cat /run/deckhand/shop-id 2>/dev/null)

# Prints the version of the shop that port 80 on the server shows, or nothing.
version_on_port_80() {
  curl -s --noproxy '*' -m "${1:-2}" http://127.0.0.1:80/ 2>/dev/null | sed -n 's/.*Shop version \([0-9.]*\).*/\1/p'
}
