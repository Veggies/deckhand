# Shared by the mission scripts.
api=http://localhost:3000/tickets.json web=http://localhost:8080/
get() { curl -sS --noproxy '*' -m "${2:-3}" "$1" 2>&1; }

# Counts the original tickets in the answer on stdin.
tickets_in() {
  local text n=0 subject
  text=$(cat)
  while read -r subject; do [[ $text == *"$subject"* ]] && n=$((n + 1)); done \
    < <(sed -n 's/.*"subject": "\(.*\)".*/\1/p' /mission/helpdesk/api/srv/tickets.json)
  echo $n
}
