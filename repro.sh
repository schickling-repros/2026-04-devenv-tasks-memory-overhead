#!/usr/bin/env bash
# Measure memory footprint of `devenv tasks run` for a trivial sleep task.
# Requires: Linux (/proc-based ps). On macOS, `ps` lacks RSS access without entitlements.
set -euo pipefail
cd "$(dirname "$0")"

echo "devenv version: $(devenv --version)"
echo

devenv tasks run demo:sleep --mode before &
DEVENV_PID=$!

sleep 8  # let devenv finish shell configuration and start the child

echo "== Memory sampling (devenv pid=$DEVENV_PID) =="
printf '%-10s %-8s %-10s %-10s %-6s %s\n' TIME PID RSS_MB VSZ_MB STAT CMD
for _ in 1 2 3 4 5; do
  ts=$(date +%H:%M:%S)
  ps -o pid=,rss=,vsz=,stat=,comm= -p "$DEVENV_PID" 2>/dev/null \
    | awk -v ts="$ts" '{printf "%-10s %-8s %-10.1f %-10.1f %-6s %s\n", ts, $1, $2/1024, $3/1024, $4, $5}' || true
  for cpid in $(pgrep -P "$DEVENV_PID" 2>/dev/null || true); do
    ps -o pid=,rss=,vsz=,stat=,comm= -p "$cpid" 2>/dev/null \
      | awk -v ts="$ts" '{printf "%-10s   %-6s %-10.1f %-10.1f %-6s %s\n", ts, $1, $2/1024, $3/1024, $4, $5}'
  done
  sleep 4
done

wait "$DEVENV_PID" || true
