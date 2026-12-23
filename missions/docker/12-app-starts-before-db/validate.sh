#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
healthy=fail; waits=fail; answers=fail
db=$(newest db); app=$(newest app)

# The health check has to pass in the running database, and fail where no database runs.
if [ -n "$db" ] && [ "$(docker inspect -f '{{if .State.Running}}{{.State.Health.Status}}{{end}}' "$db" 2>/dev/null)" = healthy ]; then
  mapfile -t test < <(docker inspect "$db" | jq -r '.[0].Config.Healthcheck.Test[] | @base64')
  for i in "${!test[@]}"; do test[i]=$(base64 -d <<<"${test[i]}"); done
  [ "${test[0]}" = CMD-SHELL ] && test=(CMD /bin/sh -c "${test[1]}")
  timeout 6 docker run --rm --network none --entrypoint '' "$(docker inspect -f '{{.Image}}' "$db")" \
    timeout 3 "${test[@]:1}" >/dev/null 2>&1 || healthy=pass
fi

# The file has to make app wait for the health check, and the running containers have to match it.
config=$(cd "$project" 2>/dev/null && docker compose config --format json 2>/dev/null)
hashes=$(cd "$project" 2>/dev/null && docker compose config --hash '*' 2>/dev/null)
matches() {
  [ -n "$1" ] && [ -n "$hashes" ] && docker inspect "$1" | jq -r '.[0] | select(.State.Running) | .Config.Labels
    | "\(.["com.docker.compose.service"]) \(.["com.docker.compose.config-hash"])"' | grep -qxFf <(echo "$hashes")
}
service() { docker inspect -f '{{index .Config.Labels "com.docker.compose.service"}}' "$1" 2>/dev/null; }
if matches "$app" && matches "$db"; then
  jq -e --arg app "$(service "$app")" --arg db "$(service "$db")" \
    '.services[$app].depends_on[$db].condition == "service_healthy"' <<<"$config" >/dev/null 2>&1 && waits=pass
fi

page_works && answers=pass
echo $healthy
echo $waits
echo $answers
