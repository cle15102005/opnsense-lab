#!/usr/bin/env bash
# Configure VLAN 20 Netplan interface on Mon-Stack (Ubuntu) and launch all Docker stacks.
# Usage: sudo ./monstack.sh [parent_interface]

set -euo pipefail

IFACE="${1:-enp0s3}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cat > /etc/netplan/01-vlan20.yaml <<EOF
network:
  version: 2
  ethernets:
    ${IFACE}:
      dhcp4: false
  vlans:
    vlan20:
      id: 20
      link: ${IFACE}
      addresses:
        - 10.10.20.20/24
      routes:
        - to: default
          via: 10.10.20.1
      nameservers:
        addresses:
          - 10.10.20.1
EOF

chmod 600 /etc/netplan/01-vlan20.yaml
netplan apply

docker compose -f "${REPO_ROOT}/docker/logging/compose.yml" up -d
docker compose -f "${REPO_ROOT}/docker/metrics/compose.yml" up -d
docker compose -f "${REPO_ROOT}/docker/sso/compose.yml" up -d

docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
