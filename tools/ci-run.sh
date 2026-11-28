#!/bin/bash
# Run a command (or a script read from stdin) and, when it fails, turn the tail of its output into a GitHub
# Actions error annotation. The raw job logs are not readable through the API without admin rights; annotations are.
#   tools/ci-run.sh TITLE command args...
#   tools/ci-run.sh TITLE <<'EOS' ... EOS
title="${1:?title}"; shift
log="$(mktemp)"
if [ $# -gt 0 ]; then
    "$@" 2>&1 | tee "$log"
else
    script="$(mktemp)"; cat > "$script"
    bash -eo pipefail "$script" 2>&1 | tee "$log"
fi
rc="${PIPESTATUS[0]}"
if [ "$rc" -ne 0 ]; then
    msg="$(tail -n 80 "$log" | cut -c1-300 | tail -c 3500)"
    msg="${msg//'%'/'%25'}"; msg="${msg//$'\r'/'%0D'}"; msg="${msg//$'\n'/'%0A'}"
    echo "::error title=${title} failed (exit ${rc})::${msg}"
fi
exit "$rc"
