#!/usr/bin/env bash
# Verify firewall segmentation and service reachability from a given lab zone.
# Usage: ./verify.sh <wan|dmz|lan|wifi>

set -u

ZONE="${1:-}"
TIMEOUT=3
PASS=0
FAIL=0

check_tcp() {
  local label="$1"
  local host="$2"
  local port="$3"
  local expect="$4" # allow | block

  if nc -z -w "$TIMEOUT" "$host" "$port" >/dev/null 2>&1; then
    actual="allow"
  else
    actual="block"
  fi

  if [ "$actual" = "$expect" ]; then
    printf "[PASS] %-42s (expected=%s, actual=%s)\n" "$label" "$expect" "$actual"
    PASS=$((PASS + 1))
  else
    printf "[FAIL] %-42s (expected=%s, actual=%s)\n" "$label" "$expect" "$actual"
    FAIL=$((FAIL + 1))
  fi
}

case "$ZONE" in
  wan)
    check_tcp "WAN -> VIP HTTP (80)"          192.168.100.1 80   allow
    check_tcp "WAN -> VIP HTTPS (443)"        192.168.100.1 443  allow
    check_tcp "WAN -> Firewall WebGUI (8443)" 192.168.100.1 8443 block
    check_tcp "WAN -> Firewall SSH (22)"      192.168.100.1 22   block
    check_tcp "WAN -> LAN Mon-Stack (3000)"   10.10.20.20   3000 block
    ;;
  dmz)
    check_tcp "DMZ -> LAN Admin-PC (22)"      10.10.20.10   22   block
    check_tcp "DMZ -> LAN Mon-Stack (3000)"   10.10.20.20   3000 block
    check_tcp "DMZ -> Firewall WebGUI (8443)" 10.10.10.1    8443 block
    check_tcp "DMZ -> Firewall DNS (53)"      10.10.10.1    53   allow
    ;;
  lan)
    check_tcp "LAN -> OPNsense Master (8443)" 10.10.20.2    8443 allow
    check_tcp "LAN -> OPNsense Backup (8443)" 10.10.20.3    8443 allow
    check_tcp "LAN -> DMZ Web (80)"           10.10.10.10   80   allow
    check_tcp "LAN -> Grafana (3000)"         10.10.20.20   3000 allow
    check_tcp "LAN -> Keycloak (8080)"        10.10.20.20   8080 allow
    ;;
  wifi)
    check_tcp "WiFi -> LAN Admin-PC (22)"     10.10.20.10   22   block
    check_tcp "WiFi -> LAN Mon-Stack (3000)"  10.10.20.20   3000 block
    check_tcp "WiFi -> DMZ Web (80)"          10.10.10.10   80   block
    check_tcp "WiFi -> Firewall WebGUI (8443)" 10.10.30.1   8443 block
    check_tcp "WiFi -> Firewall DNS (53)"     10.10.30.1    53   allow
    ;;
  *)
    echo "Usage: $0 <wan|dmz|lan|wifi>" >&2
    exit 1
    ;;
esac

printf "\nSummary (%s): %d passed, %d failed\n" "$ZONE" "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
