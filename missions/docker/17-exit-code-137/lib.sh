# Shared by the mission scripts.
report=/work/sales/reports/2026-12-21.txt
max=$((128 * 1024 * 1024))
report_ok() { cmp -s "$report" /run/deckhand/expected-report; }

# The memory limit in compose.yaml in bytes, or 0 when there is none.
file_limit() {
  (cd /work/sales 2>/dev/null && docker compose config --format json 2>/dev/null) |
    jq -r '.services["sales-report"] | (.mem_limit // .deploy.resources.limits.memory // 0)' 2>/dev/null
}
state() { docker inspect -f '{{.State.Status}} {{.State.ExitCode}} {{.HostConfig.Memory}}' sales-report 2>/dev/null; }
