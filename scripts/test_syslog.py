#!/usr/bin/env python3
"""Send sample RFC 5424 syslog messages to Grafana Alloy for standalone testing."""

import socket
import sys
from datetime import datetime, timezone

HOST = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 1514

ts = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

MESSAGES = [
    f"<134>1 {ts} opnsense-master filterlog 100 - - block in on em0 proto tcp from 192.168.100.10 to 10.10.20.20 port 3000",
    f"<132>1 {ts} opnsense-master suricata 200 - - {{\"event_type\":\"alert\",\"src_ip\":\"192.168.100.10\",\"dest_ip\":\"10.10.10.10\",\"alert\":{{\"signature\":\"ET SCAN Nmap Scripting Engine\"}}}}",
    f"<131>1 {ts} opnsense-master kernel - - - carp: demoted by 240 to 240 (MASTER -> BACKUP on em0)",
]


def main() -> None:
    with socket.create_connection((HOST, PORT), timeout=5) as sock:
        for msg in MESSAGES:
            sock.sendall((msg + "\n").encode("utf-8"))
            print(f"Sent: {msg}")


if __name__ == "__main__":
    main()
