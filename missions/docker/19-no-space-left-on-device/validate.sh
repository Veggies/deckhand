#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
yes() { if "$@"; then echo pass; else echo fail; fi; }
saves() { [ "$(health)" = ok ]; }
space() { [ "$(free_mb)" -ge 30 ]; }
limited() { local b; b=$(log_limit); [ -n "$b" ] && [ "${b%.*}" -ge 0 ] && [ "${b%.*}" -le 10485760 ]; }
kept() {
  [ "$(bookings_count)" -ge 24 ] &&
    [ "$(cat "$disk/bookings-2025/_data/bookings-2025.csv" 2>/dev/null | wc -c)" = 4000000 ]
}
yes saves
yes space
yes limited
yes kept
