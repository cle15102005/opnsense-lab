#!/bin/sh
# Configure 802.1Q VLAN subinterface on Alpine Linux clients attached to net-lan-trunk.
# Usage:
#   ./vlan.sh 10 10.10.10.10/24 10.10.10.1   # DMZ-Web (static)
#   ./vlan.sh 20 10.10.20.10/24 10.10.20.1   # Admin-PC (static)
#   ./vlan.sh 30 dhcp                        # WiFi-Guest (DHCP)

set -eu

VLAN_ID="${1:-}"
MODE="${2:-}"
GATEWAY="${3:-}"
IFACE="eth0"

if [ -z "$VLAN_ID" ] || [ -z "$MODE" ]; then
  echo "Usage: $0 <vlan_id> <ip/cidr|dhcp> [gateway]" >&2
  exit 1
fi

modprobe 8021q
grep -qxF "8021q" /etc/modules 2>/dev/null || echo "8021q" >> /etc/modules

if [ "$MODE" = "dhcp" ]; then
  cat > /etc/network/interfaces <<EOF
auto lo
iface lo inet loopback

auto ${IFACE}
iface ${IFACE} inet manual
    up ip link set ${IFACE} up

auto ${IFACE}.${VLAN_ID}
iface ${IFACE}.${VLAN_ID} inet dhcp
    vlan-raw-device ${IFACE}
EOF
else
  if [ -z "$GATEWAY" ]; then
    echo "Gateway is required for static mode." >&2
    exit 1
  fi

  cat > /etc/network/interfaces <<EOF
auto lo
iface lo inet loopback

auto ${IFACE}
iface ${IFACE} inet manual
    up ip link set ${IFACE} up

auto ${IFACE}.${VLAN_ID}
iface ${IFACE}.${VLAN_ID} inet static
    address ${MODE}
    gateway ${GATEWAY}
    vlan-raw-device ${IFACE}
EOF

  echo "nameserver ${GATEWAY}" > /etc/resolv.conf
fi

rc-service networking restart
ip -br addr show "${IFACE}.${VLAN_ID}"
