#!/usr/bin/env bash
out=$(bash /mission/probe.sh)
say() { if "$@"; then echo pass; else echo fail; fi; }

listed() { local n; for n in web1 web2 web3; do grep -q "^$n " <<<"$out" || return 1; done; }
right_server() { local n; for n in web1 web2 web3; do grep -qx "$n ok $n" <<<"$out" || return 1; done; }
all_answer() { [ -n "$out" ] && ! grep -qv '^[^ ]* ok ' <<<"$out"; }

say listed
say right_server
say all_answer
exit 0
