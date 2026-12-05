#!/bin/bash
# Measures Spacemap's footprint and reads opt-in HUD timing marks.
# Usage: scripts/perf.sh [seconds]   (default 10)
set -euo pipefail
seconds="${1:-10}"
pid=$(pgrep -x Spacemap || true)
if [ -z "$pid" ]; then
  echo "Spacemap is not running. Launch it, show the HUD once, then rerun."
  exit 1
fi
echo "pid $pid, sampling ${seconds}s"
samples=0
cpu_total=0
rss_peak=0
while [ "$samples" -lt "$seconds" ]; do
  line=$(ps -o %cpu=,rss= -p "$pid")
  cpu=$(echo "$line" | awk '{print $1}')
  rss=$(echo "$line" | awk '{print $2}')
  cpu_total=$(echo "$cpu_total + $cpu" | bc)
  [ "$rss" -gt "$rss_peak" ] && rss_peak=$rss
  sleep 1
  samples=$((samples + 1))
done
echo "avg CPU: $(echo "scale=2; $cpu_total / $samples" | bc)%"
echo "peak RSS: $(echo "scale=1; $rss_peak / 1024" | bc) MB"
echo
echo "HUD marks from the last minute (needs SPACEMAP_PERF=1 before launch):"
log show --last 1m --style compact --predicate 'eventMessage CONTAINS "spacemap/perf"' 2>/dev/null | tail -20 || true
