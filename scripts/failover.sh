#!/usr/bin/env bash
# Measure CARP failover latency and TCP session continuity via pfsync.
# Run on WAN-Attacker (192.168.100.10) while powering off OPNsense-Master.
# Prerequisite: start `iperf3 -s` on DMZ-Web (10.10.10.10) with port 5201 temporarily allowed or test HTTP download.

set -u

TARGET="${1:-192.168.100.1}"
DURATION="${2:-30}"
OUT_DIR="evidence"
mkdir -p "$OUT_DIR"

PING_LOG="$OUT_DIR/11_failover_ping.log"

echo "Starting continuous ICMP probe to ${TARGET} for ${DURATION}s (interval=0.2s)..."
echo "Power off OPNsense-Master now to measure CARP convergence."

ping -i 0.2 -w "$DURATION" "$TARGET" | while IFS= read -r line; do
  printf "[%s] %s\n" "$(date -u +"%H:%M:%S.%3N")" "$line"
done | tee "$PING_LOG"

echo "Saved ICMP failover trace to $PING_LOG"
