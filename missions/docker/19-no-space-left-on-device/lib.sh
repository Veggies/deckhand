# Shared by the mission scripts.
disk=/var/lib/docker/volumes
health() { curl -s --noproxy '*' -m "${1:-2}" http://localhost:8080/cgi-bin/health 2>/dev/null; }
free_mb() { df -k "$disk" | awk 'NR > 1 { print int($(NF-2) / 1024) }'; }
bookings_count() { ls "$disk/bookings-data/_data" 2>/dev/null | grep -c '^booking-'; }

# The most that Docker keeps of the scanner's log, in bytes. -1 means no limit, and nothing means no container.
log_limit() {
  docker ps -q --filter ancestor=scanner:1.9 | xargs -r docker inspect 2>/dev/null | jq -r '
    def bytes: ascii_downcase | capture("^(?<n>[0-9.]+) *(?<u>[kmg]?)i?b?$")
      | (.n | tonumber) * ({"": 1, k: 1024, m: 1048576, g: 1073741824}[.u]);
    [.[].HostConfig.LogConfig | (.Config // {}) as $c
      | if .Type == "none" then 0
        elif .Type == "local" then (($c["max-size"] // "20m") | bytes) * (($c["max-file"] // "5") | tonumber)
        elif $c["max-size"] then ($c["max-size"] | bytes) * (($c["max-file"] // "1") | tonumber)
        else -1 end]
    | if length == 0 then empty elif min < 0 then -1 else add end'
}
