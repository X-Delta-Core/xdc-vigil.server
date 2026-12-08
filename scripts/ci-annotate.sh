#!/usr/bin/env bash
# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:ff8b18c04d6ae219 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
# Runs a command; if it fails, publishes the last lines of its output as a GitHub Actions error annotation.
# Annotations are readable through the public API without signing in, so a failure can be diagnosed from outside.
# Usage: bash scripts/ci-annotate.sh "<title>" <command> [args...]
set -uo pipefail
title=$1; shift
log=$(mktemp)
"$@" 2>&1 | tee "$log"
code=${PIPESTATUS[0]}
if [ "$code" -ne 0 ]; then
    tail -n 80 "$log" | sed -e 's/%/%25/g' -e 's/\r//g' | awk 'BEGIN{ORS="%0A"} {print}' > "$log.msg"
    echo "::error title=${title} (exit ${code})::$(cat "$log.msg")"
fi
rm -f "$log" "$log.msg"
exit "$code"
