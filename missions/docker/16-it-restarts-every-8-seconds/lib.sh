# Shared by the mission scripts.
page() { curl -s --noproxy '*' -m "${1:-2}" http://localhost:8080/ 2>/dev/null; }

# Counts the original items that the page on stdin shows with the original number in stock.
items_shown() {
  local html n=0 item count
  html=$(cat)
  while IFS=, read -r item count; do
    [[ $html == *"<li>$item: $count</li>"* ]] && n=$((n + 1))
  done < <(sed 1d /mission/stock.csv)
  echo $n
}

# One line per container made from the image: status, restart policy, restarts, exit code, name.
app_containers() {
  docker ps -aq --filter ancestor=stockroom:3.2 | xargs -r docker inspect \
    -f '{{.State.Status}} {{.HostConfig.RestartPolicy.Name}} {{.RestartCount}} {{.State.ExitCode}} {{slice .Name 1}}' 2>/dev/null
}
