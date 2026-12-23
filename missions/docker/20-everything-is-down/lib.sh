# Shared by the mission scripts.
page() { curl -sS --noproxy '*' -m "${1:-3}" http://localhost:8080/ 2>&1; }

# Counts the original products that the page on stdin shows with the original price.
products_shown() {
  local html n=0 product price
  html=$(cat)
  while IFS=, read -r product price; do
    [[ $html == *"<li>$product: \$$price</li>"* ]] && n=$((n + 1))
  done < <(sed 1d /mission/products.csv)
  echo $n
}

# One line per container of the project: service, state, health, exit code.
services() {
  docker ps -aq --filter label=com.docker.compose.project=market --filter label=com.docker.compose.oneoff=False |
    xargs -r docker inspect -f '{{index .Config.Labels "com.docker.compose.service"}} {{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.State.ExitCode}}' 2>/dev/null
}
