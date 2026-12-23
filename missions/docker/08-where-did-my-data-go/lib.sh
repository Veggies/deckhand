# Shared by the mission scripts.
total=$(wc -l < /mission/entries.txt)

page() { curl -s --noproxy '*' -m "${1:-3}" http://127.0.0.1:8080/ 2>/dev/null; }

# How many of the old entries are in the text on stdin.
count_entries() {
  local text n=0 line
  text=$(cat)
  while IFS= read -r line; do [[ $text == *"$line"* ]] && n=$((n + 1)); done < /mission/entries.txt
  echo $n
}

# The running container that publishes port 8080.
on_port() {
  local c
  for c in $(docker ps --format '{{.Names}}'); do
    docker port "$c" 2>/dev/null | grep -q ':8080$' && { echo "$c"; return; }
  done
}
